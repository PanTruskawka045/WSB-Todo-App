import 'dart:async';

import 'package:flutter/material.dart';

import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';

class TaskDeadline extends StatefulWidget {
  const TaskDeadline({super.key, required this.dueDate, required this.status});

  final DateTime dueDate;
  final TaskStatus status;

  @override
  State<TaskDeadline> createState() => _TaskDeadlineState();
}

class _TaskDeadlineState extends State<TaskDeadline> {
  Timer? _timer;

  DateTime get _overdueFrom {
    final date = widget.dueDate;
    // Firestore stores the calendar date in UTC. The deadline ends locally.
    return DateTime(date.year, date.month, date.day + 1);
  }

  @override
  void initState() {
    super.initState();
    _scheduleWarning();
  }

  @override
  void didUpdateWidget(covariant TaskDeadline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dueDate != widget.dueDate ||
        oldWidget.status != widget.status) {
      _scheduleWarning();
    }
  }

  void _scheduleWarning() {
    _timer?.cancel();
    if (widget.status == TaskStatus.done) return;

    final remaining = _overdueFrom.difference(DateTime.now());
    if (remaining > Duration.zero) {
      _timer = Timer(remaining, () => setState(_scheduleWarning));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final date = MaterialLocalizations.of(context)
        .formatCompactDate(widget.dueDate);
    final isOverdue =
        widget.status != TaskStatus.done &&
        !DateTime.now().isBefore(_overdueFrom);

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'Termin: $date',
          style: theme.textTheme.labelLarge?.copyWith(color: colors.primary),
        ),
        if (isOverdue)
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.errorContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: colors.onErrorContainer,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Po terminie',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
