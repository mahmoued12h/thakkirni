import 'package:flutter/material.dart';

abstract final class AppColors {
  // Approved Thakkirni identity: deep navy + ice blue, with restrained ivory.
  static const navy = Color(0xFF0B1B2B);
  static const deepNavy = Color(0xFF071321);
  static const midnight = Color(0xFF071321);
  static const darkCard = Color(0xFF102338);
  static const midEmerald = Color(0xFF18364F); // legacy name retained for compatibility
  static const emerald = Color(0xFF0B1B2B); // legacy name retained for compatibility
  static const turquoise = Color(0xFF24465F);
  static const iceBlue = Color(0xFFB9E2EF);
  static const ice = Color(0xFFC7E8F2);
  static const iceMuted = Color(0xFF86BFD4);
  static const gold = Color(0xFF9CCFE0); // legacy semantic name; rendered as ice blue
  static const softGold = Color(0xFFC7E8F2);
  static const cream = Color(0xFFF3F8FB);
}

abstract final class ThakkirniTheme {
  static ThemeData get light => _build(
        brightness: Brightness.light,
        scaffold: AppColors.cream,
        surface: Colors.white,
        primary: AppColors.navy,
        accent: AppColors.iceMuted,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        scaffold: AppColors.midnight,
        surface: AppColors.darkCard,
        primary: AppColors.iceMuted,
        accent: AppColors.ice,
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
        margin: const EdgeInsets.symmetric(vertical: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .45)),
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
        indicatorColor: accent.withValues(alpha: .2),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          fontSize: 11,
        )),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: scheme.onPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}
