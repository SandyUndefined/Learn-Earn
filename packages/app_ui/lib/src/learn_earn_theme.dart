import 'package:flutter/material.dart';

abstract final class LearnEarnPalette {
  static const emerald = Color(0xFF10B981);
  static const sky = Color(0xFF38BDF8);
  static const sunshine = Color(0xFFFACC15);
  static const grape = Color(0xFF8B5CF6);
  static const ink = Color(0xFF172033);
  static const cloud = Color(0xFFF8FAFC);
}

abstract final class LearnEarnTheme {
  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: LearnEarnPalette.emerald,
      primary: LearnEarnPalette.emerald,
      secondary: LearnEarnPalette.sky,
      tertiary: LearnEarnPalette.grape,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: LearnEarnPalette.cloud,
      appBarTheme: const AppBarTheme(
        backgroundColor: LearnEarnPalette.cloud,
        centerTitle: false,
        elevation: 0,
        foregroundColor: LearnEarnPalette.ink,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        selectedItemColor: colorScheme.primary,
        unselectedItemColor: LearnEarnPalette.ink.withValues(alpha: 0.58),
        type: BottomNavigationBarType.fixed,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: LearnEarnPalette.ink.withValues(alpha: 0.08)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: LearnEarnPalette.ink,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
