import 'package:flutter/material.dart';

/// Colour system for CV Analyzer (v0.2.0).
///
/// Professional, flat colour — no gradients, no glow. A deep navy anchors
/// the app bar, teal carries primary actions, and the semantic colours
/// (green success, amber warning, red urgent, blue info) are always paired
/// with a number or label so colour is never the only signal.
///
/// Light theme: deeper warm background, white cards, plainly visible
/// borders (the white-on-white failure of an earlier pass must not return).
/// Dark theme: deep navy-charcoal surfaces with the same accent family and
/// light, readable text.
class AppTheme {
  // --- Brand / semantic anchors -------------------------------------------
  static const Color navy = Color(0xFF0F2A43);
  static const Color navyDeep = Color(0xFF0A1E31);
  static const Color teal = Color(0xFF0E6B6B);
  static const Color tealBright = Color(0xFF2AA198);
  static const Color success = Color(0xFF1E7A34);
  static const Color warning = Color(0xFF9A6206);
  static const Color danger = Color(0xFFB3261E);
  static const Color info = Color(0xFF1D5FA8);
  static const Color amberFill = Color(0xFFF2B33D);

  // --- Light surfaces -------------------------------------------------------
  static const Color background = Color(0xFFE3D9C4);
  static const Color card = Color(0xFFFFFFFF);
  static const Color raised = Color(0xFFD8CBAE);
  static const Color ink = Color(0xFF1C1A17);
  static const Color secondary = Color(0xFF4E463C);
  static const Color muted = Color(0xFF6B6154);
  static const Color hairline = Color(0xFFA8946F);

  /// Kept for compatibility; the old single redline accent is now [danger].
  static const Color accent = danger;

  // --- Dark surfaces --------------------------------------------------------
  static const Color darkBackground = Color(0xFF10161D);
  static const Color darkCard = Color(0xFF1A232E);
  static const Color darkRaised = Color(0xFF28333F);
  static const Color darkInk = Color(0xFFF2EEE6);
  static const Color darkSecondary = Color(0xFFC9C2B4);
  static const Color darkMuted = Color(0xFF9AA3AD);
  static const Color darkHairline = Color(0xFF46525F);

  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  // --- Theme-aware accessors ------------------------------------------------
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
  static Color inkOf(BuildContext c) => isDark(c) ? darkInk : ink;
  static Color secondaryOf(BuildContext c) =>
      isDark(c) ? darkSecondary : secondary;
  static Color mutedOf(BuildContext c) => isDark(c) ? darkMuted : muted;
  static Color cardOf(BuildContext c) => isDark(c) ? darkCard : card;
  static Color raisedOf(BuildContext c) => isDark(c) ? darkRaised : raised;
  static Color hairlineOf(BuildContext c) =>
      isDark(c) ? darkHairline : hairline;

  /// Band colour for a 0-100 score or percent: green / amber / red.
  /// Always shown next to the number itself.
  static Color bandColor(num value, {bool dark = false}) {
    if (value >= 70) return dark ? const Color(0xFF4CC38A) : success;
    if (value >= 40) return dark ? amberFill : warning;
    return dark ? const Color(0xFFFF8A80) : danger;
  }

  static Color bandColorOf(BuildContext c, num value) =>
      bandColor(value, dark: isDark(c));

  /// Priority tag colours: (background, border, text) for high/medium/low.
  static (Color, Color, Color) priorityColors(BuildContext c, String priority) {
    final dark = isDark(c);
    switch (priority) {
      case 'high':
        return dark
            ? (
                const Color(0xFF4A1F1C),
                const Color(0xFFFF8A80),
                const Color(0xFFFFC9C4),
              )
            : (const Color(0xFFFBE9E7), danger, const Color(0xFF7A1610));
      case 'medium':
        return dark
            ? (const Color(0xFF453512), amberFill, const Color(0xFFFFD98A))
            : (
                const Color(0xFFFFF3D6),
                const Color(0xFFB57E10),
                const Color(0xFF6E4A03),
              );
      default:
        return dark
            ? (
                const Color(0xFF16324D),
                const Color(0xFF7FB3E8),
                const Color(0xFFB9D6F5),
              )
            : (const Color(0xFFE3EEF9), info, const Color(0xFF123E6B));
    }
  }

  /// Skill-category chip colours: (background, border, text). Tinted by
  /// category with a visible border and dark readable text in light mode,
  /// light readable text on a deep tint in dark mode.
  static (Color, Color, Color) categoryColors(BuildContext c, String category) {
    final dark = isDark(c);
    // category -> (light bg, border, light text, dark bg, dark text)
    const table = <String, (Color, Color, Color, Color, Color)>{
      'Mobile': (
        Color(0xFFE0F2F1),
        Color(0xFF0E6B6B),
        Color(0xFF084C4C),
        Color(0xFF0C3333),
        Color(0xFF9ADCD6),
      ),
      'Web': (
        Color(0xFFE3EEF9),
        Color(0xFF1D5FA8),
        Color(0xFF123E6B),
        Color(0xFF16324D),
        Color(0xFFB9D6F5),
      ),
      'Languages': (
        Color(0xFFF3E8F7),
        Color(0xFF6A3D9A),
        Color(0xFF44236B),
        Color(0xFF2E1F45),
        Color(0xFFD3B8F0),
      ),
      'Data': (
        Color(0xFFE6F4EA),
        Color(0xFF1E7A34),
        Color(0xFF124D21),
        Color(0xFF173B22),
        Color(0xFFA9DDB5),
      ),
      'Tools': (
        Color(0xFFFFF3D6),
        Color(0xFFB57E10),
        Color(0xFF6E4A03),
        Color(0xFF453512),
        Color(0xFFFFD98A),
      ),
      'Core CS': (
        Color(0xFFFBE9E7),
        Color(0xFFB3261E),
        Color(0xFF7A1610),
        Color(0xFF4A1F1C),
        Color(0xFFFFC9C4),
      ),
    };
    final row =
        table[category] ??
        (const Color(0xFFECE7DC), hairline, ink, darkRaised, darkInk);
    return dark ? (row.$4, row.$2, row.$5) : (row.$1, row.$2, row.$3);
  }

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final bg = dark ? darkBackground : background;
    final surface = dark ? darkCard : card;
    final raisedC = dark ? darkRaised : raised;
    final text = dark ? darkInk : ink;
    final secondaryC = dark ? darkSecondary : secondary;
    final mutedC = dark ? darkMuted : muted;
    final border = dark ? darkHairline : hairline;
    final primary = dark ? tealBright : teal;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: Colors.white,
        secondary: navy,
        onSecondary: Colors.white,
        error: dark ? const Color(0xFFFF8A80) : danger,
        onError: Colors.white,
        surface: surface,
        onSurface: text,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: dark ? navyDeep : navy,
        foregroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: Border(bottom: BorderSide(color: border, width: 1.2)),
        titleTextStyle: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        iconTheme: const IconThemeData(color: Colors.white, size: 20),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: dark ? tealBright : teal,
        unselectedItemColor: mutedC,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
      iconTheme: IconThemeData(color: secondaryC, size: 20),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          disabledBackgroundColor: raisedC,
          disabledForegroundColor: mutedC,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: dark ? tealBright : navy,
          backgroundColor: surface,
          side: BorderSide(color: border, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: dark ? tealBright : teal,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: border, width: 1.2),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: raisedC,
        selectedColor: teal,
        checkmarkColor: Colors.white,
        side: BorderSide(color: border, width: 1.2),
        labelStyle: TextStyle(fontSize: 13, color: text),
        secondaryLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: mutedC),
        labelStyle: TextStyle(color: secondaryC),
        contentPadding: const EdgeInsets.all(14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: border, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: border, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: dark ? const Color(0xFFFF8A80) : danger,
            width: 1.2,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(
            color: dark ? const Color(0xFFFF8A80) : danger,
            width: 2,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: raisedC,
        linearMinHeight: 6,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dark ? darkRaised : navy,
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: secondaryC,
        collapsedIconColor: secondaryC,
        textColor: text,
        collapsedTextColor: text,
        shape: const Border(),
        collapsedShape: const Border(),
      ),
      textTheme: TextTheme(
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: text,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: text,
        ),
        bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: text),
        bodySmall: TextStyle(fontSize: 12, height: 1.4, color: mutedC),
      ),
    );
  }
}
