import 'package:wsb_todo_app/features/tasks/domain/models/task_draft.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';

class TodoTask extends TaskDraft {
  const TodoTask({
    required this.id,
    required super.title,
    required super.description,
    required super.dueDate,
    super.location,
    super.locationAddress,
    this.status = TaskStatus.notStarted,
    this.hasPendingWrites = false,
  });

  final String id;
  final TaskStatus status;
  final bool hasPendingWrites;
}
