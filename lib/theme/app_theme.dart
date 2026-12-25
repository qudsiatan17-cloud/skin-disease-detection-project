import 'package:flutter/material.dart';

/// Calm "clinical teal" palette with warm accents.
class AppColors {
  static const primary = Color(0xFF0E7C86);
  static const primaryDark = Color(0xFF0A5A62);
  static const primaryLight = Color(0xFF4FB3BF);
  static const background = Color(0xFFF3F8F9);
  static const border = Color(0xFFE1EBED);
  static const ink = Color(0xFF15323A);
  static const muted = Color(0xFF5F7B81);

  static const warn = Color(0xFFE8963A);
  static const warnBg = Color(0xFFFFF4E4);

  // Class colours (used for bars, chips, triage)
  static const bcc = Color(0xFFE8833A); // orange
  static const mel = Color(0xFFD64545); // red
  static const nev = Color(0xFF2E9E6B); // green

  // Extra accents for icon badges
  static const purple = Color(0xFF7B61FF);
  static const blue = Color(0xFF3B82F6);
  static const pink = Color(0xFFE05297);
  static const amber = Color(0xFFF2A541);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0B6B74), Color(0xFF15919C), Color(0xFF4FB3BF)],
  );

  static Color forClass(String label) => switch (label) {
        'BCC' => bcc,
        'MEL' => mel,
        _ => nev,
      };
}

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    surface: Colors.white,
  );

  const stadium = StadiumBorder();

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: AppColors.ink,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: stadium,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(54),
        shape: stadium,
        side: const BorderSide(color: AppColors.primary, width: 1.4),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      shape: Border(),
      collapsedShape: Border(),
    ),
  );
}
