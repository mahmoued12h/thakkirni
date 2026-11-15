import 'package:flutter/material.dart';

/// Canonical Thakkirni palette: deep navy, icy blue, warm ivory and restrained gold.
abstract final class AppColors {
  static const navy = Color(0xFF101D35);
  static const navyDeep = Color(0xFF091426);
  static const navySoft = Color(0xFF1B2D4B);
  static const iceBlue = Color(0xFFDCEBFA);
  static const iceBlueStrong = Color(0xFF9FC5EA);
  static const iceMuted = Color(0xFFB8CDE2);
  static const ivory = Color(0xFFFAF7F0);
  static const ivoryDeep = Color(0xFFF1EBDD);
  static const gold = Color(0xFFD6B66A);
  static const goldSoft = Color(0xFFE8D6A6);
  static const white = Color(0xFFFFFFFF);

  // Compatibility aliases for older feature code.
  static const emerald = navy;
  static const midEmerald = navySoft;
  static const turquoise = iceBlueStrong;
  static const cream = ivory;
  static const midnight = navyDeep;
  static const darkCard = navySoft;
  static const softGold = goldSoft;
  static const ice = iceBlue;
}

abstract final class ThakkirniTheme {
  static ThemeData get light => _build(
        brightness: Brightness.light,
        scaffold: AppColors.ivory,
        surface: AppColors.white,
        primary: AppColors.navy,
        accent: AppColors.gold,
        secondary: AppColors.iceBlueStrong,
        onPrimary: AppColors.white,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        scaffold: AppColors.navyDeep,
        surface: AppColors.navySoft,
        primary: AppColors.iceBlue,
        accent: AppColors.gold,
        secondary: AppColors.iceBlueStrong,
        onPrimary: AppColors.navyDeep,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color scaffold,
    required Color surface,
    required Color primary,
    required Color accent,
    required Color secondary,
    required Color onPrimary,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      surface: surface,
      primary: primary,
      onPrimary: onPrimary,
      secondary: secondary,
      onSecondary: AppColors.navyDeep,
    );
    final outline = brightness == Brightness.light
        ? AppColors.navy.withValues(alpha: .14)
        : AppColors.iceBlue.withValues(alpha: .16);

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
          side: BorderSide(color: outline, width: 0.8),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scaffold,
        foregroundColor:
            brightness == Brightness.light ? AppColors.navy : AppColors.ivory,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: secondary.withValues(alpha: .28),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          color: states.contains(WidgetState.selected)
              ? (brightness == Brightness.light
                  ? AppColors.navy
                  : AppColors.iceBlue)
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
          foregroundColor: onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: outline,
        thickness: 0.8,
        space: 24,
      ),
    );
  }
}
