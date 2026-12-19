import 'package:flutter/material.dart';

abstract final class AppTheme {
  static final dark = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xffa78bfa),
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xff101116),
  );
}
