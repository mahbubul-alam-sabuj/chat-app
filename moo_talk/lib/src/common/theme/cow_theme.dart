import 'package:flutter/material.dart';

class CowTheme {
  CowTheme._();

  static const primary = Color(0xFF6D4C41);
  static const canvas = Color(0xFFF1E0B8);
  static const accent = Color(0xFF392A1C);

  static final theme = ThemeData(
    colorScheme: const ColorScheme.light(
      primary: primary,
      secondary: canvas,
      surface: Colors.white,
      onPrimary: Colors.white,
      onSecondary: accent,
      onSurface: accent,
    ),
    scaffoldBackgroundColor: canvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: accent,
      foregroundColor: Colors.white,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(color: accent, fontWeight: FontWeight.bold),
      titleLarge: TextStyle(color: accent, fontWeight: FontWeight.bold),
      bodyMedium: TextStyle(color: accent),
    ),
  );
}
