import 'package:flutter/material.dart';

class SovereignColors {
  const SovereignColors._();

  static const Color obsidian = Color(0xFF0C0D10);
  static const Color slateSurface = Color(0xFF15171D);
  static const Color slateElevated = Color(0xFF1E212A);
  static const Color gold = Color(0xFFD6A44B);
  static const Color goldLight = Color(0xFFF0CB7B);
  static const Color crimson = Color(0xFFC94A4A);
  static const Color emerald = Color(0xFF4CA97D);
  static const Color oceanDark = Color(0xFF101926);
  static const Color oceanLight = Color(0xFF28415E);
  static const Color parchment = Color(0xFFF3ECDD);
  static const Color parchmentSurface = Color(0xFFE8DEC8);
  static const Color ink = Color(0xFF1B1915);
}

class SovereignTheme {
  const SovereignTheme._();

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: SovereignColors.gold,
      onPrimary: SovereignColors.obsidian,
      secondary: SovereignColors.goldLight,
      onSecondary: SovereignColors.obsidian,
      error: SovereignColors.crimson,
      onError: Colors.white,
      surface: SovereignColors.slateSurface,
      onSurface: Color(0xFFEDE9E0),
      surfaceContainerHighest: SovereignColors.slateElevated,
      outline: Color(0xFF3A3E4A),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: SovereignColors.obsidian,
      cardTheme: CardThemeData(
        color: SovereignColors.slateSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFF2A2E3A)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: SovereignColors.obsidian,
        indicatorColor: SovereignColors.gold.withValues(alpha: 0.2),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: SovereignColors.obsidian,
        foregroundColor: Color(0xFFEDE9E0),
        elevation: 0,
        centerTitle: false,
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF8C621F),
      onPrimary: Colors.white,
      secondary: Color(0xFFB58632),
      onSecondary: SovereignColors.ink,
      error: Color(0xFF9F2D2D),
      onError: Colors.white,
      surface: SovereignColors.parchmentSurface,
      onSurface: SovereignColors.ink,
      surfaceContainerHighest: Color(0xFFDCD0B6),
      outline: Color(0xFFAFA287),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: SovereignColors.parchment,
      cardTheme: CardThemeData(
        color: SovereignColors.parchmentSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFC7B99B)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: SovereignColors.parchmentSurface,
        indicatorColor: const Color(0xFF8C621F).withValues(alpha: 0.18),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: SovereignColors.parchment,
        foregroundColor: SovereignColors.ink,
        elevation: 0,
      ),
    );
  }
}
