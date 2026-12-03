import 'package:flutter/material.dart';

abstract final class Palette {
  static const background = Color(0xFFD4EEE3);
  static const primary = Color(0xFF196F5B);
  static const ink = Color(0xFF142E28);
  static const muted = Color(0xFF72827B);
  static const mint = Color(0xFFE2F7EE);
  static const blue = Color(0xFFD9E8F7);
  static const navy = Color(0xFF203977);
}

ThemeData appTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: Palette.primary,
    primary: Palette.primary,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: Palette.background,
    fontFamily: 'Arial',
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: Palette.ink,
        height: 1.15,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: Palette.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: Palette.ink,
      ),
      bodyLarge: TextStyle(fontSize: 16, color: Palette.ink),
      bodyMedium: TextStyle(fontSize: 14, color: Palette.ink),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFE8FBF2),
      foregroundColor: Palette.ink,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        textStyle: const TextStyle(
          fontFamily: 'Arial',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Palette.primary, width: 1.5),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Color(0xFFFCFFFD),
      indicatorColor: Palette.mint,
    ),
    dividerTheme: const DividerThemeData(color: Color(0xFFB7DDCC)),
  );
}
