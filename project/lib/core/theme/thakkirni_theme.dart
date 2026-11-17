import 'package:flutter/material.dart';

/// Single source of truth for the approved Thakkirni navy / petrol / gold identity.
abstract final class AppColors {
  static const navy = Color(0xFF0B1F3B);
  static const petrol = Color(0xFF0F4C5C);
  static const turquoise = Color(0xFF1F7A7A);
  static const gold = Color(0xFFD4AF37);
  static const ivory = Color(0xFFF8F4E8);
  static const white = Color(0xFFFFFFFF);
  static const softGold = Color(0xFFE7C76A);
  static const mutedGold = Color(0xFFC6A24A);
  static const deepNavy = Color(0xFF071629);
  static const cardNavy = Color(0xFF102B49);
  static const cardPetrol = Color(0xFF123F4C);
  static const borderGold = Color(0x66D4AF37);

  // Compatibility aliases for existing feature widgets. All resolve to the
  // approved palette; no emerald colors remain in the rendered interface.
  static const emerald = navy;
  static const midEmerald = petrol;
  static const midnight = deepNavy;
  static const darkCard = cardNavy;
  static const cream = ivory;
  static const ice = ivory;
  static const iceBlue = softGold;
  static const iceMuted = mutedGold;
}

abstract final class ThakkirniTheme {
  static ThemeData get light => _build(
        brightness: Brightness.light,
        scaffold: AppColors.ivory,
        surface: AppColors.white,
        primary: AppColors.navy,
        accent: AppColors.gold,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        scaffold: AppColors.deepNavy,
        surface: AppColors.cardNavy,
        primary: AppColors.softGold,
        accent: AppColors.turquoise,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color scaffold,
    required Color surface,
    required Color primary,
    required Color accent,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.petrol,
      brightness: brightness,
      surface: surface,
      primary: primary,
      secondary: accent,
    ).copyWith(
      tertiary: AppColors.turquoise,
      surface: surface,
      outline: AppColors.mutedGold.withValues(alpha: .48),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      dividerColor: AppColors.gold.withValues(alpha: .20),
      iconTheme: IconThemeData(color: scheme.primary),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.turquoise,
        selectionColor: AppColors.turquoise.withValues(alpha: .22),
        selectionHandleColor: AppColors.gold,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: AppColors.gold.withValues(alpha: .24),
            width: 0.8,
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
        backgroundColor: brightness == Brightness.dark
            ? AppColors.cardNavy
            : AppColors.white,
        indicatorColor: AppColors.gold.withValues(alpha: .20),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          color: states.contains(WidgetState.selected)
              ? (brightness == Brightness.dark ? AppColors.softGold : AppColors.navy)
              : scheme.onSurfaceVariant,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          fontSize: 11,
        )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.gold
              : scheme.onSurfaceVariant,
        )),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: brightness == Brightness.dark
              ? AppColors.navy
              : AppColors.ivory,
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
          borderSide: BorderSide(color: AppColors.gold.withValues(alpha: .30)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.gold.withValues(alpha: .24)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.turquoise, width: 1.5),
        ),
      ),
    );
  }
}
