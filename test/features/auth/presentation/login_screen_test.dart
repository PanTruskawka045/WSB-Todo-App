import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wsb_todo_app/features/auth/presentation/screens/login_screen.dart';

void main() {
  testWidgets('Login screen shows the logo above the Google button', (
    tester,
  ) async {
    var signInCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          onSignIn: () async => signInCalls++,
          onEmailSignIn: (email, password) async {},
          onRegister: (email, password) async {},
        ),
      ),
    );

    final logo = find.byIcon(Icons.checklist_rounded);
    final button = find.widgetWithText(OutlinedButton, 'Zaloguj z Google');
    expect(logo, findsOneWidget);
    expect(button, findsOneWidget);
    expect(tester.getCenter(logo).dy, lessThan(tester.getCenter(button).dy));
    expect(
      tester.getCenter(find.text('Zaloguj')).dy,
      lessThan(tester.getCenter(find.text('lub')).dy),
    );
    expect(
      tester.getCenter(find.text('lub')).dy,
      lessThan(tester.getCenter(button).dy),
    );

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(signInCalls, 1);
  });
}
