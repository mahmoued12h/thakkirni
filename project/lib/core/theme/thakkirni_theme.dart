import 'package:flutter/material.dart';

abstract final class AppColors {
  static const emerald = Color(0xFF0D4A3E);
  static const midEmerald = Color(0xFF146354);
  static const turquoise = Color(0xFF1B7A68);
  static const gold = Color(0xFFD4AF37);
  static const cream = Color(0xFFFAF7F0);
  static const midnight = Color(0xFF0B1622);
  static const darkCard = Color(0xFF132334);
  static const softGold = Color(0xFFE5C158);
}

abstract final class ThakkirniTheme {
  static ThemeData get light => _build(
        brightness: Brightness.light,
        scaffold: AppColors.cream,
        surface: Colors.white,
        primary: AppColors.emerald,
        gold: AppColors.gold,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        scaffold: AppColors.midnight,
        surface: AppColors.darkCard,
        primary: AppColors.turquoise,
        gold: AppColors.softGold,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color scaffold,
    required Color surface,
    required Color primary,
    required Color gold,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      surface: surface,
      primary: primary,
      secondary: gold,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: gold.withValues(alpha: .18),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
    );
  }
}
