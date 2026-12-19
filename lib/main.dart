import 'package:flutter/widgets.dart';

import 'package:wsb_todo_app/app/app.dart';
import 'package:wsb_todo_app/app/bootstrap.dart';

Future<void> main() async {
  await initializeApp();
  runApp(const MyApp());
}
