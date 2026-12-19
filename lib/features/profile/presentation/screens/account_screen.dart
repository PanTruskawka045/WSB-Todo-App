import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:wsb_todo_app/features/auth/domain/google_profile.dart';
import 'package:wsb_todo_app/features/profile/data/user_profiles.dart';
import 'package:wsb_todo_app/features/profile/presentation/widgets/user_avatar.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    required this.user,
    required this.googleProfile,
    required this.onSignOut,
  });

  final User user;
  final Future<GoogleProfile>? googleProfile;
  final Future<void> Function() onSignOut;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late Future<void> _profileSave = _saveProfile();

  Future<void> _saveProfile() async {
    final user = widget.user;
    final profile = await widget.googleProfile;
    await saveUserProfile(
      user,
      googleProfile: profile?.uid == user.uid ? profile?.data : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserAvatar(photoUrl: user.photoURL),
                  const SizedBox(height: 16),
                  Text(
                    user.displayName ?? user.email ?? 'Użytkownik',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<void>(
                    future: _profileSave,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const CircularProgressIndicator(
                          semanticsLabel: 'Zapisywanie profilu',
                        );
                      }
                      if (snapshot.hasError) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Nie udało się zapisać profilu.'),
                            TextButton(
                              onPressed: () => setState(() {
                                _profileSave = _saveProfile();
                              }),
                              child: const Text('Spróbuj ponownie'),
                            ),
                          ],
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton.icon(
              onPressed: widget.onSignOut,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Wyloguj się'),
            ),
          ),
        ],
      ),
    );
  }
}
