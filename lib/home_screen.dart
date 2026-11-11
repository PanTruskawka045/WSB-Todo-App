import 'package:flutter/material.dart';

import 'task_deadline.dart';
import 'task_details_screen.dart';
import 'task_form_sheet.dart';
import 'todo_tasks.dart';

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
            _TaskList(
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

class _TaskList extends StatelessWidget {
  const _TaskList({
    required this.tasks,
    required this.onEditTask,
    required this.onUpdateStatus,
    required this.onDeleteTask,
  });

  final Stream<List<TodoTask>> tasks;
  final Future<void> Function(String taskId, TaskDraft task) onEditTask;
  final Future<void> Function(String taskId, TaskStatus status) onUpdateStatus;
  final Future<void> Function(String taskId) onDeleteTask;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
        if (tasks.isEmpty) return const _EmptyTaskList();

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          itemCount: tasks.length,
          separatorBuilder: (context, index) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final task = tasks[index];
            return Card(
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (context) => TaskDetailsScreen(
                      task: task,
                      onEdit: (draft) => onEditTask(task.id, draft),
                      onStatusChanged: (status) =>
                          onUpdateStatus(task.id, status),
                      onDelete: () => onDeleteTask(task.id),
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              style: theme.textTheme.titleMedium,
                            ),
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
                          TaskDeadline(
                            dueDate: task.dueDate,
                            status: task.status,
                          ),
                          Text(
                            task.status.label,
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _EmptyTaskList extends StatelessWidget {
  const _EmptyTaskList();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Icon(
                Icons.checklist_rounded,
                size: 36,
                color: colors.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Brak zadań', style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}
