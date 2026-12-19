import 'package:flutter/material.dart';

import 'package:wsb_todo_app/features/tasks/domain/models/task_draft.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/task_status.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/todo_task.dart';
import 'package:wsb_todo_app/features/tasks/presentation/screens/task_form_sheet.dart';
import 'package:wsb_todo_app/features/tasks/presentation/widgets/task_list.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.account,
    required this.tasks,
    required this.onAddTask,
    required this.onEditTask,
    required this.onUpdateStatus,
    required this.onDeleteTask,
  });

  final Widget account;
  final Stream<List<TodoTask>> tasks;
  final Future<void> Function(TaskDraft) onAddTask;
  final Future<void> Function(String taskId, TaskDraft task) onEditTask;
  final Future<void> Function(String taskId, TaskStatus status) onUpdateStatus;
  final Future<void> Function(String taskId) onDeleteTask;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.list_alt_outlined),
      selectedIcon: Icon(Icons.list_alt_rounded),
      label: 'Lista zadań',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline_rounded),
      selectedIcon: Icon(Icons.person_rounded),
      label: 'Konto',
    ),
  ];

  int _selectedIndex = 0;

  void _showAddTask() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => TaskFormSheet(onSave: widget.onAddTask),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        centerTitle: false,
        titleSpacing: 24,
        title: Text(
          _destinations[_selectedIndex].label,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (_selectedIndex == 0)
            IconButton(
              tooltip: 'Dodaj zadanie',
              onPressed: _showAddTask,
              icon: const Icon(Icons.add_rounded),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            TaskList(
              tasks: widget.tasks,
              onEditTask: widget.onEditTask,
              onUpdateStatus: widget.onUpdateStatus,
              onDeleteTask: widget.onDeleteTask,
            ),
            widget.account,
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: colors.surfaceContainer,
        indicatorColor: colors.primaryContainer,
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: _destinations,
      ),
    );
  }
}
