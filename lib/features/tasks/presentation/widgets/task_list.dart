import 'package:flutter/material.dart';

import 'package:wsb_todo_app/features/tasks/domain/models/task_draft.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/todo_task.dart';
import 'package:wsb_todo_app/features/tasks/presentation/screens/task_details_screen.dart';
import 'package:wsb_todo_app/features/tasks/presentation/widgets/empty_task_list.dart';
import 'package:wsb_todo_app/features/tasks/presentation/widgets/task_card.dart';

class TaskList extends StatelessWidget {
  const TaskList({
    super.key,
    required this.tasks,
    required this.onEditTask,
    required this.onUpdateStatus,
    required this.onDeleteTask,
  });

  final Stream<List<TodoTask>> tasks;
  final Future<void> Function(String taskId, TaskDraft task) onEditTask;
  final Future<void> Function(String taskId, TaskStatus status) onUpdateStatus;
  final Future<void> Function(String taskId) onDeleteTask;

  void _openTask(BuildContext context, TodoTask task) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => TaskDetailsScreen(
          task: task,
          onEdit: (draft) => onEditTask(task.id, draft),
          onStatusChanged: (status) => onUpdateStatus(task.id, status),
          onDelete: () => onDeleteTask(task.id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TodoTask>>(
      stream: tasks,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Nie udało się pobrać zadań.'));
        }
        final tasks = snapshot.data;
        if (tasks == null) {
          return const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Pobieranie zadań',
            ),
          );
        }
        if (tasks.isEmpty) return const EmptyTaskList();

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          itemCount: tasks.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) => TaskCard(
            task: tasks[index],
            onTap: () => _openTask(context, tasks[index]),
          ),
        );
      },
    );
  }
}
