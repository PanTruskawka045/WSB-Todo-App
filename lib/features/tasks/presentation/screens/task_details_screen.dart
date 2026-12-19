import 'package:flutter/material.dart';

import 'package:wsb_todo_app/features/location/domain/task_address.dart';
import 'package:wsb_todo_app/features/location/presentation/screens/task_location_screen.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_draft.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/todo_task.dart';
import 'package:wsb_todo_app/features/tasks/presentation/screens/task_form_sheet.dart';
import 'package:wsb_todo_app/features/tasks/presentation/widgets/task_deadline.dart';
import 'package:wsb_todo_app/features/tasks/presentation/widgets/task_status_selector.dart';

class TaskDetailsScreen extends StatefulWidget {
  const TaskDetailsScreen({
    super.key,
    required this.task,
    required this.onStatusChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final TodoTask task;
  final Future<void> Function(TaskStatus) onStatusChanged;
  final Future<void> Function(TaskDraft) onEdit;
  final Future<void> Function() onDelete;

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  late TaskDraft _task = widget.task;
  late TaskStatus _status = widget.task.status;
  bool _saving = false;
  bool _saveFailed = false;
  bool _deleting = false;
  bool _editing = false;

  bool get _busy => _saving || _deleting || _editing;

  void _editTask() {
    if (_busy) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) =>
          TaskFormSheet(initialTask: _task, onSave: _saveEdit),
    );
  }

  Future<void> _saveEdit(TaskDraft task) async {
    setState(() => _editing = true);
    try {
      await widget.onEdit(task);
      if (mounted) _task = task;
    } finally {
      if (mounted) setState(() => _editing = false);
    }
  }

  Future<void> _changeStatus(TaskStatus? status) async {
    if (status == null || status == _status || _busy) return;
    final previousStatus = _status;
    setState(() {
      _status = status;
      _saving = true;
      _saveFailed = false;
    });

    try {
      await widget.onStatusChanged(status);
      if (mounted) setState(() => _saving = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = previousStatus;
        _saving = false;
        _saveFailed = true;
      });
    }
  }

  Future<void> _deleteTask() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Usunąć zadanie?'),
        content: Text(_task.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;

    setState(() {
      _deleting = true;
      _saveFailed = false;
    });
    try {
      await widget.onDelete();
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nie udało się usunąć zadania. Spróbuj ponownie.'),
        ),
      );
      return;
    }

    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = _task;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Szczegóły zadania'),
        actions: [
          IconButton(
            tooltip: 'Edytuj zadanie',
            onPressed: _busy ? null : _editTask,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Usuń zadanie',
            onPressed: _busy ? null : _deleteTask,
            color: theme.colorScheme.error,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(task.title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            TaskDeadline(dueDate: task.dueDate, status: _status),
            if (task.description.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(task.description),
            ],
            if (task.location case final location?) ...[
              const SizedBox(height: 16),
              Text(task.locationAddress ?? taskAddressUnavailable),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (context) => TaskLocationScreen.preview(
                              location: location,
                              address: task.locationAddress,
                            ),
                          ),
                        ),
                  icon: const Icon(Icons.place_outlined),
                  label: const Text('Pokaż lokalizację na mapie'),
                ),
              ),
            ],
            const SizedBox(height: 28),
            Text('Status', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            TaskStatusSelector(
              status: _status,
              enabled: !_busy,
              onChanged: _changeStatus,
            ),
            if (_saving || _deleting)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(
                  semanticsLabel: _deleting
                      ? 'Usuwanie zadania'
                      : 'Zapisywanie statusu',
                ),
              ),
            if (_saveFailed)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Nie udało się zapisać statusu. Spróbuj ponownie.',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
