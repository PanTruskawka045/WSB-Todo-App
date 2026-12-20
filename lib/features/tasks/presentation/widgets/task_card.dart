import 'package:flutter/material.dart';

import 'package:wsb_todo_app/features/tasks/domain/models/todo_task.dart';
import 'package:wsb_todo_app/features/tasks/presentation/widgets/task_deadline.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({super.key, required this.task, required this.onTap});

  final TodoTask task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(task.title, style: theme.textTheme.titleMedium),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              if (task.description.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(task.description),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TaskDeadline(dueDate: task.dueDate, status: task.status),
                  Text(task.status.label, style: theme.textTheme.labelLarge),
                  if (task.hasPendingWrites)
                    const Text('Oczekuje na synchronizację'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
