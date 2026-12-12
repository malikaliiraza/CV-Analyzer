import 'package:flutter/material.dart';

/// Paper-and-ink theme for CV Analyzer.
///
/// The chrome stays quiet: warm paper surfaces, ink text in three roles and
/// hairline borders. One toned redline accent marks the score arc, the
/// margin tick on each fix and genuine gaps or errors. Nothing else is
/// coloured, so the score figure is the one moment that carries colour.
class AppTheme {
  static const Color background = Color(0xFFE9E1CF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color raised = Color(0xFFDCD0B6);
  static const Color ink = Color(0xFF1F1B16);
  static const Color secondary = Color(0xFF5E554A);
  static const Color muted = Color(0xFF7B7266);

  /// Toned redline red. Used sparingly, never as a surface fill.
  static const Color accent = Color(0xFFA63D2A);
  static const Color danger = accent;

  /// Visible warm border so cards read against the paper background.
  static const Color hairline = Color(0xFFBFAE92);

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.light(
        primary: ink,
        secondary: accent,
        surface: card,
        onPrimary: card,
        onSurface: ink,
        error: accent,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF241E16),
        foregroundColor: Color(0xFFFFFFFF),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: hairline, width: 1.2)),
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Color(0xFFFFFFFF),
        ),
        iconTheme: IconThemeData(color: Color(0xFFFFFFFF), size: 20),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: card,
        selectedItemColor: ink,
        unselectedItemColor: muted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
      iconTheme: const IconThemeData(color: secondary, size: 20),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ink,
          foregroundColor: card,
          disabledBackgroundColor: raised,
          disabledForegroundColor: muted,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          backgroundColor: card,
          side: const BorderSide(color: hairline, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: secondary,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      cardTheme: const CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: hairline, width: 1.2),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: raised,
        side: BorderSide(color: hairline, width: 1.2),
        labelStyle: TextStyle(fontSize: 13, color: ink),
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        hintStyle: const TextStyle(color: muted),
        contentPadding: const EdgeInsets.all(16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: hairline, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: hairline, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: ink, width: 2),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: ink,
        linearTrackColor: raised,
        linearMinHeight: 6,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: TextStyle(color: card, fontSize: 14),
        behavior: SnackBarBehavior.floating,
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: ink,
        ),
        bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: ink),
        bodySmall: TextStyle(fontSize: 12, height: 1.4, color: muted),
      ),
    );
  }
}
