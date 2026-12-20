import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

import 'package:wsb_todo_app/features/tasks/domain/models/task_draft.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/todo_task.dart';

/// Translates between Firestore documents and task models.
abstract final class TaskMapper {
  static TodoTask fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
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
      hasPendingWrites: document.metadata.hasPendingWrites,
    );
  }

  static Map<String, Object> toFields(TaskDraft task) {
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
}
