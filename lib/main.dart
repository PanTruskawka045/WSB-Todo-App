import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_options.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'todo_tasks.dart';
import 'user_avatar.dart';
import 'user_profiles.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WSB Todo',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pl'), Locale('en')],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xffa78bfa),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xff101116),
      ),
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

typedef _GoogleProfile = ({String? uid, Map<String, dynamic>? data});

class _AuthGateState extends State<_AuthGate> {
  final _auth = FirebaseAuth.instance;
  final _googleSignIn = GoogleSignIn.instance;
  Future<_GoogleProfile>? _googleProfile;
  late final _authState = _auth.authStateChanges();
  late final _googleInitialization = _googleSignIn.initialize(
    clientId: defaultTargetPlatform == TargetPlatform.iOS
        ? DefaultFirebaseOptions.ios.iosClientId
        : null,
  );

  Future<void> _signInWithGoogle() async {
    if (defaultTargetPlatform == TargetPlatform.iOS &&
        DefaultFirebaseOptions.ios.iosClientId == null) {
      throw StateError('Missing Google OAuth client ID for iOS.');
    }

    await _googleInitialization;
    try {
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw StateError('Google did not return an ID token.');
      }
      // The auth stream can emit before signInWithCredential returns its profile.
      final googleProfile = _auth
          .signInWithCredential(GoogleAuthProvider.credential(idToken: idToken))
          .then(
            (result) => (
              uid: result.user?.uid,
              data: result.additionalUserInfo?.profile,
            ),
          );
      _googleProfile = googleProfile;
      await googleProfile;
    } on GoogleSignInException catch (error) {
      if (error.code != GoogleSignInExceptionCode.canceled) rethrow;
    }
  }

  Future<void> _signOut() async {
    final usesGoogle =
        _auth.currentUser?.providerData.any(
          (provider) => provider.providerId == 'google.com',
        ) ??
        false;
    if (usesGoogle) {
      try {
        await _googleInitialization;
        await _googleSignIn.signOut();
      } on Exception catch (error) {
        debugPrint('Google sign-out failed: ${error.runtimeType}');
      }
    }

    try {
      await _auth.signOut();
      _googleProfile = null;
    } on FirebaseAuthException catch (error) {
      debugPrint('Firebase sign-out failed: ${error.code}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not sign out. Try again.')),
        );
      }
    }
  }

  Future<void> _signInWithEmail(String email, String password) async {
    _googleProfile = null;
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> _registerWithEmail(String email, String password) async {
    _googleProfile = null;
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authState,
      initialData: _auth.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null) {
          return LoginScreen(
            onSignIn: _signInWithGoogle,
            onEmailSignIn: _signInWithEmail,
            onRegister: _registerWithEmail,
          );
        }

        return _SignedInScreen(
          key: ValueKey(user.uid),
          user: user,
          googleProfile: _googleProfile,
          onSignOut: _signOut,
        );
      },
    );
  }
}

class _SignedInScreen extends StatefulWidget {
  const _SignedInScreen({
    super.key,
    required this.user,
    required this.googleProfile,
    required this.onSignOut,
  });

  final User user;
  final Future<_GoogleProfile>? googleProfile;
  final Future<void> Function() onSignOut;

  @override
  State<_SignedInScreen> createState() => _SignedInScreenState();
}

class _SignedInScreenState extends State<_SignedInScreen> {
  late Future<void> _profileSave = _saveProfile();
  late final _taskRepository = TaskRepository(widget.user.uid);
  late final _tasks = _taskRepository.watch();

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

    return HomeScreen(
      tasks: _tasks,
      onAddTask: _taskRepository.add,
      onEditTask: _taskRepository.updateDetails,
      onUpdateStatus: _taskRepository.updateStatus,
      onDeleteTask: _taskRepository.delete,
      account: Padding(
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
      ),
    );
  }
}
