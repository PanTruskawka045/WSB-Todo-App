import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:wsb_todo_app/features/tasks/data/task_mapper.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_draft.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/todo_task.dart';

class TaskRepository {
  TaskRepository(String uid, {FirebaseFirestore? firestore})
    : _tasks = (firestore ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(uid)
          .collection('tasks');

  final CollectionReference<Map<String, dynamic>> _tasks;

  Stream<List<TodoTask>> watch() {
    return _tasks
        .orderBy('dueDate')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(TaskMapper.fromDocument).toList());
  }

  Future<void> add(TaskDraft task) async {
    await _tasks.add({
      ...TaskMapper.toFields(task),
      'status': TaskStatus.notStarted.name,
    });
  }

  Future<void> updateDetails(String taskId, TaskDraft task) {
    return _tasks.doc(taskId).update({
      ...TaskMapper.toFields(task),
      if (task.location == null) 'location': FieldValue.delete(),
      if (task.location == null || task.locationAddress == null)
        'locationAddress': FieldValue.delete(),
    });
  }

  Future<void> updateStatus(String taskId, TaskStatus status) {
    return _tasks.doc(taskId).update({'status': status.name});
  }

  Future<void> delete(String taskId) => _tasks.doc(taskId).delete();
}
