import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:wsb_todo_app/features/tasks/data/task_repository.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_draft.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';

void main() {
  late _OfflineFirestore firestore;
  late TaskRepository repository;
  late List<Object> syncErrors;

  setUp(() {
    firestore = _OfflineFirestore();
    syncErrors = [];
    repository = TaskRepository(
      'owner',
      firestore: firestore,
      onSyncError: (error, stackTrace) => syncErrors.add(error),
    );
  });

  tearDown(() async {
    // Let all simulated server futures settle before the test ends.
    for (final acknowledgment in firestore.acknowledgments) {
      if (!acknowledgment.isCompleted) acknowledgment.complete();
    }
    await Future<void>.delayed(Duration.zero);
    expect(firestore.activeDocumentListeners, 0);
  });

  test(
    'Adding offline completes locally and reconnecting does not duplicate it',
    () async {
      await repository.add(_draft()).timeout(const Duration(seconds: 2));

      final offlineTasks = await repository.watch().first;
      expect(offlineTasks.single.title, 'Offline task');
      expect(firestore.acknowledgments.single.isCompleted, isFalse);

      // Opening the repository again reads the same queued document.
      final reopened = TaskRepository('owner', firestore: firestore);
      expect((await reopened.watch().first).single.id, offlineTasks.single.id);
      expect(
        await TaskRepository('other-user', firestore: firestore).watch().first,
        isEmpty,
      );

      firestore.acknowledgments.single.complete();
      await Future<void>.delayed(Duration.zero);
      expect(
        (await repository.watch().first).single.id,
        offlineTasks.single.id,
      );
      expect(syncErrors, isEmpty);
    },
  );

  test(
    'Saving waits for the local cache rather than just starting a write',
    () async {
      final localWrite = Completer<void>();
      firestore.beforeLocalWrite = localWrite.future;
      var saved = false;
      final saving = repository.add(_draft()).then((_) => saved = true);
      await Future<void>.delayed(Duration.zero);
      expect(saved, isFalse);
      expect(await repository.watch().first, isEmpty);

      localWrite.complete();
      await saving.timeout(const Duration(seconds: 2));
      expect(saved, isTrue);
      expect(firestore.acknowledgments.single.isCompleted, isFalse);
    },
  );

  test(
    'Edits, status and deletion also finish with no server acknowledgment',
    () async {
      await repository.add(_draft(location: const LatLng(52.23, 21.01)));
      final id = (await repository.watch().first).single.id;

      await repository
          .updateStatus(id, TaskStatus.inProgress)
          .timeout(const Duration(seconds: 2));
      await repository
          .updateDetails(id, _draft(title: 'Edited offline'))
          .timeout(const Duration(seconds: 2));
      final edited = (await repository.watch().first).single;
      expect(edited.id, id);
      expect(edited.title, 'Edited offline');
      expect(edited.status, TaskStatus.inProgress);
      expect(edited.location, isNull);
      expect(edited.locationAddress, isNull);

      await repository.delete(id).timeout(const Duration(seconds: 2));
      expect(await repository.watch().first, isEmpty);
      expect(firestore.acknowledgments, hasLength(4));
      expect(
        firestore.acknowledgments.every((ack) => !ack.isCompleted),
        isTrue,
      );

      for (final ack in firestore.acknowledgments) {
        ack.complete();
      }
      await Future<void>.delayed(Duration.zero);
      expect(await repository.watch().first, isEmpty);
      expect(syncErrors, isEmpty);
    },
  );

  test(
    'A cached task does not acknowledge an edit until new fields are applied',
    () async {
      await repository.add(_draft(location: const LatLng(52.23, 21.01)));
      final original = (await repository.watch().first).single;
      final localWrite = Completer<void>();
      firestore.beforeLocalWrite = localWrite.future;
      var saved = false;
      final saving = repository
          .updateDetails(original.id, _draft(title: 'Changed'))
          .then((_) => saved = true);
      await Future<void>.delayed(Duration.zero);
      expect(saved, isFalse);

      localWrite.complete();
      await saving.timeout(const Duration(seconds: 2));
      final edited = (await repository.watch().first).single;
      expect(edited.title, 'Changed');
      expect(edited.location, isNull);
      expect(edited.locationAddress, isNull);
    },
  );

  test(
    'An immediate write failure reaches the form and releases its listener',
    () async {
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      firestore.nextWriteError = error;

      await expectLater(repository.add(_draft()), throwsA(same(error)));
      expect(await repository.watch().first, isEmpty);
      expect(syncErrors, isEmpty);
    },
  );

  test(
    'A server rejection after local acceptance reports a synchronization error',
    () async {
      await repository.add(_draft()).timeout(const Duration(seconds: 2));
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );

      firestore.acknowledgments.single.completeError(error);
      await Future<void>.delayed(Duration.zero);
      expect(syncErrors, [same(error)]);
    },
  );
}

TaskDraft _draft({String title = 'Offline task', LatLng? location}) =>
    TaskDraft(
      title: title,
      description: 'Saved without internet',
      dueDate: DateTime(2026, 12, 20),
      location: location,
      locationAddress: location == null ? null : 'Warszawa',
    );

/// Applies writes to the fake cache but keeps server acknowledgments pending.
/// FakeFirebaseFirestore alone completes writes immediately, even offline.
class _OfflineFirestore extends FakeFirebaseFirestore {
  final acknowledgments = <Completer<void>>[];
  Future<void>? beforeLocalWrite;
  Object? nextWriteError;
  int activeDocumentListeners = 0;

  Future<void> queue(Future<void> Function() apply) async {
    if (nextWriteError case final error?) {
      nextWriteError = null;
      throw error;
    }
    final acknowledgment = Completer<void>();
    acknowledgments.add(acknowledgment);
    await beforeLocalWrite;
    await apply();
    await acknowledgment.future;
  }

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _OfflineCollection(super.collection(collectionPath), this);
}

// Test doubles implement the same sealed interfaces as fake_cloud_firestore.
// ignore: subtype_of_sealed_class
class _OfflineCollection implements CollectionReference<Map<String, dynamic>> {
  _OfflineCollection(this.delegate, this.store);

  final CollectionReference<Map<String, dynamic>> delegate;
  final _OfflineFirestore store;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _OfflineDocument(delegate.doc(path), store);

  @override
  Query<Map<String, dynamic>> orderBy(
    Object field, {
    bool descending = false,
  }) => delegate.orderBy(field, descending: descending);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _OfflineDocument implements DocumentReference<Map<String, dynamic>> {
  _OfflineDocument(this.delegate, this.store);

  final DocumentReference<Map<String, dynamic>> delegate;
  final _OfflineFirestore store;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _OfflineCollection(delegate.collection(collectionPath), store);

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) =>
      store.queue(() => delegate.set(data, options));

  @override
  Future<void> update(Map<Object, Object?> data) =>
      store.queue(() => delegate.update(data));

  @override
  Future<void> delete() => store.queue(delegate.delete);

  @override
  Stream<DocumentSnapshot<Map<String, dynamic>>> snapshots({
    bool includeMetadataChanges = false,
    ListenSource source = ListenSource.defaultSource,
  }) async* {
    expect(source, ListenSource.cache);
    store.activeDocumentListeners++;
    try {
      yield* delegate.snapshots(includeMetadataChanges: includeMetadataChanges);
    } finally {
      store.activeDocumentListeners--;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
