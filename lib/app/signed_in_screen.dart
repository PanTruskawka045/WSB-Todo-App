import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:wsb_todo_app/app/home_screen.dart';
import 'package:wsb_todo_app/features/auth/domain/google_profile.dart';
import 'package:wsb_todo_app/features/profile/presentation/screens/account_screen.dart';
import 'package:wsb_todo_app/features/tasks/data/task_repository.dart';

/// Binds the current user's data to the application's screens.
class SignedInScreen extends StatefulWidget {
  const SignedInScreen({
    super.key,
    required this.user,
    required this.googleProfile,
    required this.onSignOut,
  });

  final User user;
  final Future<GoogleProfile>? googleProfile;
  final Future<void> Function() onSignOut;

  @override
  State<SignedInScreen> createState() => _SignedInScreenState();
}

class _SignedInScreenState extends State<SignedInScreen> {
  late final _taskRepository = TaskRepository(
    widget.user.uid,
    onSyncError: _showSyncError,
  );
  late final _tasks = _taskRepository.watch();

  void _showSyncError(Object error, StackTrace stackTrace) {
    debugPrint('Task synchronization failed: $error');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Nie udało się zsynchronizować zmian. '
          'Sprawdź listę zadań i spróbuj ponownie.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return HomeScreen(
      tasks: _tasks,
      onAddTask: _taskRepository.add,
      onEditTask: _taskRepository.updateDetails,
      onUpdateStatus: _taskRepository.updateStatus,
      onDeleteTask: _taskRepository.delete,
      account: AccountScreen(
        user: widget.user,
        googleProfile: widget.googleProfile,
        onSignOut: widget.onSignOut,
      ),
    );
  }
}
