import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wsb_todo_app/email_auth_screen.dart';
import 'package:wsb_todo_app/login_screen.dart';
import 'package:wsb_todo_app/user_avatar.dart';

void main() {
  testWidgets('Registration validates inputs and sends the original password', (
    tester,
  ) async {
    (String, String)? credentials;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          onSignIn: () async {},
          onEmailSignIn: (_, _) async {},
          onRegister: (email, password) async =>
              credentials = (email, password),
        ),
      ),
    );
    await tester.tap(find.text('Zarejestruj'));
    await tester.pumpAndSettle();
    expect(find.text('Rejestracja'), findsOneWidget);
    final submit = find.text('Utwórz konto');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Wpisz poprawny adres email.'), findsOneWidget);
    expect(credentials, isNull);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '  test@example.com  ');
    await tester.enterText(fields.at(1), 'Strong password ');
    await tester.enterText(fields.at(2), 'different');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Hasła muszą być takie same.'), findsOneWidget);
    expect(credentials, isNull);

    await tester.enterText(fields.at(2), 'Strong password ');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(credentials, ('test@example.com', 'Strong password '));
    expect(find.byType(EmailAuthScreen), findsNothing);
    expect(find.text('Zaloguj z Google'), findsOneWidget);
  });

  testWidgets(
    'Email login prevents duplicate requests and allows retry after failure',
    (tester) async {
      final response = Completer<void>();
      var attempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            onSignIn: () async {},
            onRegister: (_, _) async {},
            onEmailSignIn: (_, _) async {
              attempts++;
              if (attempts == 1) await response.future;
            },
          ),
        ),
      );
      await tester.tap(find.text('Zaloguj'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsNWidgets(2));
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'test@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Strong password',
      );
      final submit = find.widgetWithText(FilledButton, 'Zaloguj się');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(attempts, 1);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Proszę czekać…'),
            )
            .onPressed,
        isNull,
      );

      response.completeError(FirebaseAuthException(code: 'invalid-credential'));
      await tester.pumpAndSettle();
      expect(find.text('Nieprawidłowy email lub hasło.'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).at(0))
            .controller!
            .text,
        'test@example.com',
      );
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.byType(EmailAuthScreen), findsNothing);
    },
  );

  testWidgets('An empty avatar URL uses the bundled placeholder', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: UserAvatar(photoUrl: '')));
    await tester.pumpAndSettle();
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.foregroundImage, isNull);
    expect(
      avatar.backgroundImage,
      const AssetImage('assets/avatar_placeholder.png'),
    );
    expect(tester.takeException(), isNull);
  });
}
