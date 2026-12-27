import 'package:flutter/material.dart';

const plum = Color(0xFF3B1F4A);
const coral = Color(0xFFFF6F61);
const lavender = Color(0xFFF3EDFB);
const lilac = Color(0xFFE4DAF3);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: plum).copyWith(
    primary: plum,
    onPrimary: Colors.white,
    secondary: coral,
    surface: lavender,
    onSurface: plum,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: lavender,
    appBarTheme: const AppBarTheme(backgroundColor: lavender, foregroundColor: plum),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: coral,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: shape,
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
    cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: shape),
  );
}
