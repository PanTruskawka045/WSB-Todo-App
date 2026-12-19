import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:wsb_todo_app/features/tasks/data/task_repository.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_draft.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late TaskRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = TaskRepository('owner', firestore: firestore);
  });

  test(
    'Tasks round-trip with calendar dates, locations and deadline order',
    () async {
      final otherUser = TaskRepository('other-user', firestore: firestore);
      await otherUser.add(_draft(title: 'Private task'));
      await repository.add(
        _draft(title: 'Later', dueDate: DateTime(2026, 12, 20)),
      );
      await repository.add(
        _draft(
          title: 'Earlier',
          dueDate: DateTime(2026, 12, 19, 23, 45),
          location: const LatLng(52.23, 21.01),
          address: 'Plac Defilad 1, Warszawa',
        ),
      );

      final tasks = await repository.watch().first;
      expect(tasks.map((task) => task.title), ['Earlier', 'Later']);
      expect(tasks.first.id, isNotEmpty);
      expect(tasks.first.description, 'Description');
      expect(tasks.first.dueDate, DateTime.utc(2026, 12, 19));
      expect(tasks.first.dueDate.isUtc, isTrue);
      expect(tasks.first.location, const LatLng(52.23, 21.01));
      expect(tasks.first.locationAddress, 'Plac Defilad 1, Warszawa');
      expect(tasks.first.status, TaskStatus.notStarted);
    },
  );

  test(
    'Editing preserves identity and status while removing a location',
    () async {
      await repository.add(
        _draft(location: const LatLng(52.23, 21.01), address: 'Old address'),
      );
      final original = (await repository.watch().first).single;
      await repository.updateStatus(original.id, TaskStatus.inProgress);
      await repository.updateDetails(original.id, _draft(title: 'Edited'));

      final edited = (await repository.watch().first).single;
      expect(edited.id, original.id);
      expect(edited.title, 'Edited');
      expect(edited.status, TaskStatus.inProgress);
      expect(edited.location, isNull);
      expect(edited.locationAddress, isNull);
      final data =
          (await firestore
                  .collection('users/owner/tasks')
                  .doc(original.id)
                  .get())
              .data()!;
      expect(data.containsKey('location'), isFalse);
      expect(data.containsKey('locationAddress'), isFalse);
    },
  );

  test(
    'Moving to a point without an address clears the previous address',
    () async {
      await repository.add(
        _draft(location: const LatLng(52.23, 21.01), address: 'Old address'),
      );
      final task = (await repository.watch().first).single;
      await repository.updateDetails(
        task.id,
        _draft(location: const LatLng(50.29, 18.67)),
      );

      final moved = (await repository.watch().first).single;
      expect(moved.location, const LatLng(50.29, 18.67));
      expect(moved.locationAddress, isNull);
    },
  );

  test(
    'Legacy statuses fall back and deletion affects only the owner',
    () async {
      final document = firestore.collection('users/owner/tasks').doc('task');
      final otherDocument = firestore
          .collection('users/other-user/tasks')
          .doc('task');
      final data = {
        'title': 'Legacy task',
        'description': '',
        'dueDate': Timestamp.fromDate(DateTime.utc(2026, 12, 19)),
        'status': 'unknown',
      };
      await document.set(data);
      await otherDocument.set(data);

      expect(
        (await repository.watch().first).single.status,
        TaskStatus.notStarted,
      );
      await repository.updateStatus('task', TaskStatus.done);
      expect((await repository.watch().first).single.status, TaskStatus.done);
      await repository.delete('task');
      expect(await repository.watch().first, isEmpty);
      expect((await otherDocument.get()).exists, isTrue);
    },
  );
}

TaskDraft _draft({
  String title = 'Task',
  DateTime? dueDate,
  LatLng? location,
  String? address,
}) => TaskDraft(
  title: title,
  description: 'Description',
  dueDate: dueDate ?? DateTime(2026, 12, 19),
  location: location,
  locationAddress: address,
);
