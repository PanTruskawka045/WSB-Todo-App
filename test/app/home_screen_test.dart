import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wsb_todo_app/app/home_screen.dart';
import 'package:wsb_todo_app/features/tasks/domain/models/todo_task.dart';

void main() {
  testWidgets('Bottom navigation switches the page and title', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          account: const Text('Profil użytkownika'),
          tasks: Stream.value(const <TodoTask>[]),
          onAddTask: (task) async {},
          onEditTask: (id, task) async {},
          onUpdateStatus: (id, status) async {},
          onDeleteTask: (id) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    Finder tab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

    expect(find.widgetWithText(AppBar, 'Lista zadań'), findsOneWidget);
    expect(find.text('Brak zadań'), findsOneWidget);
    expect(find.byTooltip('Dodaj zadanie'), findsOneWidget);

    await tester.tap(tab('Konto'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Konto'), findsOneWidget);
    expect(find.text('Profil użytkownika'), findsOneWidget);
    expect(find.text('Brak zadań'), findsNothing);
    expect(find.byTooltip('Dodaj zadanie'), findsNothing);

    await tester.tap(tab('Lista zadań'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Lista zadań'), findsOneWidget);
    expect(find.text('Brak zadań'), findsOneWidget);
  });
}
