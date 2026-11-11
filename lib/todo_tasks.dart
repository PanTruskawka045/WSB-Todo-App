import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

enum TaskStatus {
  notStarted('Nierozpoczęte'),
  inProgress('W trakcie'),
  done('Gotowe');

  const TaskStatus(this.label);

  final String label;

  static TaskStatus fromStorage(Object? value) => values.firstWhere(
    (status) => status.name == value,
    orElse: () => notStarted,
  );
}

class TaskDraft {
  const TaskDraft({
    required this.title,
    required this.description,
    required this.dueDate,
    this.location,
    this.locationAddress,
  });

  static const titleLimit = 120;
  static const descriptionLimit = 2000;

  final String title;
  final String description;
  final DateTime dueDate;
  final LatLng? location;
  final String? locationAddress;
}

class TodoTask extends TaskDraft {
  const TodoTask({
    required this.id,
    required super.title,
    required super.description,
    required super.dueDate,
    super.location,
    super.locationAddress,
    this.status = TaskStatus.notStarted,
  });

  final String id;
  final TaskStatus status;
}

class TaskRepository {
  TaskRepository(String uid)
    : _tasks = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('tasks');

  final CollectionReference<Map<String, dynamic>> _tasks;

  Stream<List<TodoTask>> watch() {
    return _tasks.orderBy('dueDate').snapshots().map((snapshot) {
      return snapshot.docs.map((document) {
        final data = document.data();
        final location = data['location'] as GeoPoint?;
        return TodoTask(
          id: document.id,
          title: data['title'] as String,
          description: data['description'] as String,
          dueDate: (data['dueDate'] as Timestamp).toDate().toUtc(),
          location: location == null
              ? null
              : LatLng(location.latitude, location.longitude),
          locationAddress: data['locationAddress'] as String?,
          status: TaskStatus.fromStorage(data['status']),
        );
      }).toList();
    });
  }

  Future<void> add(TaskDraft task) async {
    await _tasks.add({
      ..._taskFields(task),
      'status': TaskStatus.notStarted.name,
    });
  }

  Future<void> updateDetails(String taskId, TaskDraft task) {
    return _tasks.doc(taskId).update({
      ..._taskFields(task),
      if (task.location == null) 'location': FieldValue.delete(),
      if (task.location == null || task.locationAddress == null)
        'locationAddress': FieldValue.delete(),
    });
  }

  Map<String, Object> _taskFields(TaskDraft task) {
    // A deadline is a calendar date, so store the same day in every time zone.
    final dueDate = task.dueDate;
    return {
      'title': task.title,
      'description': task.description,
      'dueDate': Timestamp.fromDate(
        DateTime.utc(dueDate.year, dueDate.month, dueDate.day),
      ),
      if (task.location case final location?) ...{
        'location': GeoPoint(location.latitude, location.longitude),
        'locationAddress': ?task.locationAddress,
      },
    };
  }

  Future<void> updateStatus(String taskId, TaskStatus status) {
    return _tasks.doc(taskId).update({'status': status.name});
  }

  Future<void> delete(String taskId) => _tasks.doc(taskId).delete();
}
