import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:wsb_todo_app/features/tasks/data/task_mapper.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_draft.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/todo_task.dart';

class TaskRepository {
  TaskRepository(String uid, {FirebaseFirestore? firestore, this.onSyncError})
    : _tasks = (firestore ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(uid)
          .collection('tasks');

  final CollectionReference<Map<String, dynamic>> _tasks;

  /// Reports server rejections that arrive after a write was accepted locally.
  final void Function(Object error, StackTrace stackTrace)? onSyncError;

  Stream<List<TodoTask>> watch() {
    return _tasks
        .orderBy('dueDate')
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) => snapshot.docs.map(TaskMapper.fromDocument).toList());
  }

  Future<void> add(TaskDraft task) {
    final document = _tasks.doc();
    final fields = {
      ...TaskMapper.toFields(task),
      'status': TaskStatus.notStarted.name,
    };
    return _writeLocally(
      document,
      () => document.set(fields),
      (snapshot) => _matches(snapshot, fields),
    );
  }

  Future<void> updateDetails(String taskId, TaskDraft task) {
    final document = _tasks.doc(taskId);
    final fields = TaskMapper.toFields(task);
    final removedFields = {
      if (task.location == null) 'location',
      if (task.location == null || task.locationAddress == null)
        'locationAddress',
    };
    return _writeLocally(
      document,
      () => document.update({
        ...fields,
        for (final field in removedFields) field: FieldValue.delete(),
      }),
      (snapshot) => _matches(snapshot, fields, removedFields),
    );
  }

  Future<void> updateStatus(String taskId, TaskStatus status) {
    final document = _tasks.doc(taskId);
    final fields = {'status': status.name};
    return _writeLocally(
      document,
      () => document.update(fields),
      (snapshot) => _matches(snapshot, fields),
    );
  }

  Future<void> delete(String taskId) {
    final document = _tasks.doc(taskId);
    return _writeLocally(
      document,
      document.delete,
      (snapshot) => !snapshot.exists,
    );
  }

  // Firestore write futures wait for the server, even when persistence is on.
  // A matching cache snapshot confirms the local write without requiring a
  // connection. The SDK owns persistence, retries and synchronization.
  Future<void> _writeLocally(
    DocumentReference<Map<String, dynamic>> document,
    Future<void> Function() write,
    bool Function(DocumentSnapshot<Map<String, dynamic>>) isApplied,
  ) async {
    final accepted = Completer<void>();
    final subscription = document
        .snapshots(includeMetadataChanges: true, source: ListenSource.cache)
        .listen(
          (snapshot) {
            if (!accepted.isCompleted && isApplied(snapshot)) {
              accepted.complete();
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!accepted.isCompleted) {
              accepted.completeError(error, stackTrace);
            }
          },
        );

    try {
      unawaited(
        write().then(
          (_) {
            if (!accepted.isCompleted) accepted.complete();
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!accepted.isCompleted) {
              accepted.completeError(error, stackTrace);
            } else {
              onSyncError?.call(error, stackTrace);
            }
          },
        ),
      );
      await accepted.future;
    } finally {
      await subscription.cancel();
    }
  }

  static bool _matches(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
    Map<String, Object> fields, [
    Set<String> removedFields = const {},
  ]) {
    final data = snapshot.data();
    return data != null &&
        fields.entries.every((entry) => data[entry.key] == entry.value) &&
        removedFields.every((field) => !data.containsKey(field));
  }
}
