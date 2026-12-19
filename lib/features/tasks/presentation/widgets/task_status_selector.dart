import 'package:flutter/material.dart';

import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';

class TaskStatusSelector extends StatelessWidget {
  const TaskStatusSelector({
    super.key,
    required this.status,
    required this.enabled,
    required this.onChanged,
  });

  final TaskStatus status;
  final bool enabled;
  final ValueChanged<TaskStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: RadioGroup<TaskStatus>(
        groupValue: status,
        onChanged: onChanged,
        child: Column(
          children: [
            for (final status in TaskStatus.values)
              RadioListTile<TaskStatus>(
                value: status,
                title: Text(status.label),
                enabled: enabled,
              ),
          ],
        ),
      ),
    );
  }
}
