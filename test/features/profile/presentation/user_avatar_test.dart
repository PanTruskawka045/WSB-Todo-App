import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wsb_todo_app/features/profile/presentation/widgets/user_avatar.dart';

void main() {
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
