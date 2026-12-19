import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:wsb_todo_app/app/signed_in_screen.dart';
import 'package:wsb_todo_app/features/auth/data/auth_service.dart';
import 'package:wsb_todo_app/features/auth/presentation/screens/login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _auth = AuthService();

  Future<void> _signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      debugPrint('Firebase sign-out failed: ${error.code}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not sign out. Try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _auth.authStateChanges,
      initialData: _auth.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null) {
          return LoginScreen(
            onSignIn: _auth.signInWithGoogle,
            onEmailSignIn: _auth.signInWithEmail,
            onRegister: _auth.registerWithEmail,
          );
        }

        return SignedInScreen(
          key: ValueKey(user.uid),
          user: user,
          googleProfile: _auth.googleProfile,
          onSignOut: _signOut,
        );
      },
    );
  }
}
