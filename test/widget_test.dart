import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:wsb_todo_app/home_screen.dart';
import 'package:wsb_todo_app/login_screen.dart';
import 'package:wsb_todo_app/task_details_screen.dart';
import 'package:wsb_todo_app/task_form_sheet.dart';
import 'package:wsb_todo_app/todo_tasks.dart';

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

  testWidgets('A task needs a title and deadline before it is saved', (
    tester,
  ) async {
    final tasks = StreamController<List<TodoTask>>();
    addTearDown(tasks.close);
    TaskDraft? saved;

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('en'), Locale('pl')],
        home: HomeScreen(
          account: const SizedBox.shrink(),
          tasks: tasks.stream,
          onAddTask: (task) async {
            saved = task;
            tasks.add([
              TodoTask(
                id: 'task-1',
                title: task.title,
                description: task.description,
                dueDate: task.dueDate,
              ),
            ]);
          },
          onEditTask: (id, task) async {},
          onUpdateStatus: (id, status) async {},
          onDeleteTask: (id) async {},
        ),
      ),
    );
    tasks.add([]);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Dodaj zadanie'));
    await tester.pumpAndSettle();
    final saveButton = find.widgetWithText(FilledButton, 'Zapisz zadanie');
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
    expect(find.text('Wpisz tytuł zadania.'), findsOneWidget);
    expect(find.text('Wybierz termin.'), findsOneWidget);
    expect(saved, isNull);

    await tester.enterText(find.byType(TextFormField).at(0), '  Kupić mleko  ');
    await tester.enterText(find.byType(TextFormField).at(1), '  Dwa litry  ');
    await tester.tap(find.text('Wybierz termin'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'OK'));
    await tester.pumpAndSettle();
    expect(find.text('Wybierz termin.'), findsNothing);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(saved?.title, 'Kupić mleko');
    expect(saved?.description, 'Dwa litry');
    expect(saved?.location, isNull);
    expect(DateUtils.isSameDay(saved?.dueDate, DateTime.now()), isTrue);
    expect(find.text('Nowe zadanie'), findsNothing);
    expect(find.text('Kupić mleko'), findsOneWidget);
    expect(find.text('Dwa litry'), findsOneWidget);
    expect(find.text('Po terminie'), findsNothing);
  });

  testWidgets('Opening a task lets its owner save a new status', (
    tester,
  ) async {
    final tasks = StreamController<List<TodoTask>>();
    addTearDown(tasks.close);
    final today = DateTime.now();
    TodoTask taskWithStatus(TaskStatus status) => TodoTask(
      id: 'task-1',
      title: 'Kupić mleko',
      description: 'Dwa litry',
      dueDate: DateTime.utc(today.year, today.month, today.day - 1),
      status: status,
    );
    final writes = <(String, TaskStatus)>[];

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          account: const SizedBox.shrink(),
          tasks: tasks.stream,
          onAddTask: (task) async {},
          onEditTask: (id, task) async {},
          onUpdateStatus: (id, status) async {
            writes.add((id, status));
            if (writes.length == 1) throw StateError('Write failed');
            tasks.add([taskWithStatus(status)]);
          },
          onDeleteTask: (id) async {},
        ),
      ),
    );
    tasks.add([taskWithStatus(TaskStatus.fromStorage(null))]);
    await tester.pumpAndSettle();
    expect(find.text('Nierozpoczęte'), findsOneWidget);
    expect(find.text('Po terminie'), findsOneWidget);

    await tester.tap(find.text('Kupić mleko'));
    await tester.pumpAndSettle();
    expect(find.text('Szczegóły zadania'), findsOneWidget);
    expect(find.text('W trakcie'), findsOneWidget);
    expect(find.text('Po terminie'), findsOneWidget);
    final statusGroup = find.byType(RadioGroup<TaskStatus>);
    expect(
      tester.widget<RadioGroup<TaskStatus>>(statusGroup).groupValue,
      TaskStatus.notStarted,
    );
    expect(find.text('Po terminie'), findsOneWidget);

    await tester.tap(find.text('Gotowe'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Nie udało się zapisać statusu'),
      findsOneWidget,
    );
    expect(
      tester.widget<RadioGroup<TaskStatus>>(statusGroup).groupValue,
      TaskStatus.notStarted,
    );

    await tester.tap(find.text('Gotowe'));
    await tester.pumpAndSettle();
    expect(writes, [('task-1', TaskStatus.done), ('task-1', TaskStatus.done)]);
    expect(
      tester.widget<RadioGroup<TaskStatus>>(statusGroup).groupValue,
      TaskStatus.done,
    );
    expect(find.text('Po terminie'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Gotowe'), findsOneWidget);
    expect(find.text('Po terminie'), findsNothing);
  });

  testWidgets('Deleting a task requires confirmation and returns to the list', (
    tester,
  ) async {
    final tasks = StreamController<List<TodoTask>>();
    addTearDown(tasks.close);
    final deleted = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          account: const SizedBox.shrink(),
          tasks: tasks.stream,
          onAddTask: (task) async {},
          onEditTask: (id, task) async {},
          onUpdateStatus: (id, status) async {},
          onDeleteTask: (id) async {
            deleted.add(id);
            tasks.add([]);
          },
        ),
      ),
    );
    tasks.add([
      TodoTask(
        id: 'task-1',
        title: 'Kupić mleko',
        description: '',
        dueDate: DateTime.utc(2026, 11, 10),
      ),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kupić mleko'));
    await tester.pumpAndSettle();

    final deleteButton = find.byTooltip('Usuń zadanie');
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anuluj'));
    await tester.pumpAndSettle();
    expect(deleted, isEmpty);
    expect(find.text('Szczegóły zadania'), findsOneWidget);

    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Usuń'));
    await tester.pumpAndSettle();
    expect(deleted, ['task-1']);
    expect(find.widgetWithText(AppBar, 'Lista zadań'), findsOneWidget);
    expect(find.text('Brak zadań'), findsOneWidget);
  });

  testWidgets(
    'Editing keeps the task ID and status and refreshes its details',
    (tester) async {
      final tasks = StreamController<List<TodoTask>>();
      addTearDown(tasks.close);
      final task = TodoTask(
        id: 'task-1',
        title: 'Kupić mleko',
        description: 'Dwa litry',
        dueDate: DateTime.utc(2026, 11, 10),
        location: const LatLng(52.23, 21.01),
        locationAddress: 'Plac Defilad 1, Warszawa',
        status: TaskStatus.inProgress,
      );
      (String, TaskDraft)? saved;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en'), Locale('pl')],
          home: HomeScreen(
            account: const SizedBox.shrink(),
            tasks: tasks.stream,
            onAddTask: (task) async {},
            onEditTask: (id, draft) async {
              saved = (id, draft);
              tasks.add([
                TodoTask(
                  id: id,
                  title: draft.title,
                  description: draft.description,
                  dueDate: draft.dueDate,
                  location: draft.location,
                  locationAddress: draft.locationAddress,
                  status: task.status,
                ),
              ]);
            },
            onUpdateStatus: (id, status) async {},
            onDeleteTask: (id) async {},
          ),
        ),
      );
      tasks.add([task]);
      await tester.pumpAndSettle();
      await tester.tap(find.text(task.title));
      await tester.pumpAndSettle();
      expect(find.text(task.locationAddress!), findsOneWidget);
      await tester.tap(find.byTooltip('Edytuj zadanie'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(TaskFormSheet),
          matching: find.text(task.locationAddress!),
        ),
        findsOneWidget,
      );

      final titleField = find.byType(TextFormField).at(0);
      final descriptionField = find.byType(TextFormField).at(1);
      expect(
        tester.widget<TextFormField>(titleField).controller?.text,
        task.title,
      );
      expect(
        tester.widget<TextFormField>(descriptionField).controller?.text,
        task.description,
      );
      await tester.enterText(titleField, 'Kupić chleb');
      await tester.enterText(descriptionField, 'Razowy');

      await tester.tap(
        find.widgetWithIcon(OutlinedButton, Icons.calendar_today_outlined),
      );
      await tester.pumpAndSettle();
      final picker = find.byType(DatePickerDialog);
      expect(
        DateUtils.isSameDay(
          tester.widget<DatePickerDialog>(picker).initialDate,
          task.dueDate,
        ),
        isTrue,
      );
      await tester.tap(find.descendant(of: picker, matching: find.text('11')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Zapisz zadanie'));
      await tester.pumpAndSettle();

      expect(saved?.$1, task.id);
      expect(saved?.$2.title, 'Kupić chleb');
      expect(saved?.$2.description, 'Razowy');
      expect(saved?.$2.location, task.location);
      expect(saved?.$2.locationAddress, task.locationAddress);
      expect(
        DateUtils.isSameDay(saved?.$2.dueDate, DateTime(2026, 11, 11)),
        isTrue,
      );
      expect(find.text('Kupić chleb'), findsOneWidget);
      expect(
        tester
            .widget<RadioGroup<TaskStatus>>(find.byType(RadioGroup<TaskStatus>))
            .groupValue,
        task.status,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Kupić chleb'), findsOneWidget);
      expect(find.text(task.title), findsNothing);
    },
  );

  testWidgets('Removing a task location clears its map link after saving', (
    tester,
  ) async {
    TaskDraft? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: TaskDetailsScreen(
          task: TodoTask(
            id: 'task-1',
            title: 'Odebrać paczkę',
            description: '',
            dueDate: DateTime.utc(2026, 11, 10),
            location: const LatLng(52.23, 21.01),
            locationAddress: 'Plac Defilad 1, Warszawa',
          ),
          onStatusChanged: (_) async {},
          onEdit: (task) async => saved = task,
          onDelete: () async {},
        ),
      ),
    );

    final mapLink = find.text('Pokaż lokalizację na mapie');
    final address = find.text('Plac Defilad 1, Warszawa');
    expect(mapLink, findsOneWidget);
    expect(address, findsOneWidget);
    await tester.tap(find.byTooltip('Edytuj zadanie'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usuń lokalizację'));
    await tester.pumpAndSettle();
    expect(find.text('Dodaj lokalizację'), findsOneWidget);
    await tester.tap(find.text('Zapisz zadanie'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved?.location, isNull);
    expect(saved?.locationAddress, isNull);
    expect(mapLink, findsNothing);
    expect(address, findsNothing);
  });
}
