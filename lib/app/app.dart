import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:wsb_todo_app/app/app_theme.dart';
import 'package:wsb_todo_app/features/auth/presentation/auth_gate.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WSB Todo',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('pl'), Locale('en')],
      theme: AppTheme.dark,
      home: const AuthGate(),
    );
  }
}
