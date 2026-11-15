import 'package:flutter/material.dart';

abstract final class AppColors {
  static const emerald = Color(0xFF0D4A3E);
  static const midEmerald = Color(0xFF146354);
  static const turquoise = Color(0xFF1C7764);
  static const gold = Color(0xFFD4AF37);
  static const cream = Color(0xFFFAF7F0);
  static const midnight = Color(0xFF0B1622);
  static const darkCard = Color(0xFF142820);
  static const softGold = Color(0xFFE5C158);
  static const ice = Color(0xFFFAF7F0);
  static const iceBlue = Color(0xFFE5C158);
  static const iceMuted = Color(0xFFC7A84B);
}

abstract final class ThakkirniTheme {
  static ThemeData get light => _build(
        brightness: Brightness.light,
        scaffold: AppColors.cream,
        surface: Colors.white,
        primary: AppColors.emerald,
        accent: AppColors.gold,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        scaffold: AppColors.midnight,
        surface: AppColors.darkCard,
        primary: AppColors.softGold,
        accent: AppColors.gold,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color scaffold,
    required Color surface,
    required Color primary,
    required Color accent,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      surface: surface,
      primary: primary,
      secondary: accent,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: .45),
            width: 0.7,
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: accent.withValues(alpha: .18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          fontSize: 11,
        )),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: scheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}
