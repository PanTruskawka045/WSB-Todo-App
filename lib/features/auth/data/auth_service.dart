import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:wsb_todo_app/features/auth/domain/google_profile.dart';
import 'package:wsb_todo_app/firebase_options.dart';

/// Coordinates Firebase sessions and the Google profile from a pending sign-in.
class AuthService {
  final _auth = FirebaseAuth.instance;
  final _googleSignIn = GoogleSignIn.instance;
  Future<GoogleProfile>? _googleProfile;
  late final authStateChanges = _auth.authStateChanges();
  late final _googleInitialization = _googleSignIn.initialize(
    clientId: defaultTargetPlatform == TargetPlatform.iOS
        ? DefaultFirebaseOptions.ios.iosClientId
        : null,
  );

  User? get currentUser => _auth.currentUser;

  Future<GoogleProfile>? get googleProfile => _googleProfile;

  Future<void> signInWithGoogle() async {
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
      // Publish the future before the auth stream can emit the signed-in user.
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

  Future<void> signInWithEmail(String email, String password) async {
    _googleProfile = null;
    await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> registerWithEmail(String email, String password) async {
    _googleProfile = null;
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    final usesGoogle =
        currentUser?.providerData.any(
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

    await _auth.signOut();
    _googleProfile = null;
  }
}
