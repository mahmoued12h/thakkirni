// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';

import 'app_palettes.dart';

/// Single source of truth for the Thakkirni warm identity (ivory/sand, coffee brown,
/// soft gold; warm dark mode). User-approved 2026-12-01. Legacy token names
/// (navy, petrol, turquoise...) are kept so call sites stay stable; values are warm.
abstract final class AppColors {
  static const navy = Color(0xFF4B3426);
  static const petrol = Color(0xFF6B4A35);
  static const turquoise = Color(0xFFC0774F);
  static const gold = Color(0xFFC9A227);
  static const ivory = Color(0xFFFAF6EC);
  static const white = Color(0xFFFFFFFF);
  static const softGold = Color(0xFFD9B64A);
  static const mutedGold = Color(0xFFB89B4C);
  static const deepNavy = Color(0xFF1B1611);
  static const cardNavy = Color(0xFF262019);
  static const cardPetrol = Color(0xFF2E2620);
  static const borderGold = Color(0x66C9A227);

  static const midnight = deepNavy;
  static const darkCard = cardNavy;
  static const cream = ivory;
  static const ice = ivory;
  static const iceBlue = softGold;
  static const iceMuted = mutedGold;
}

abstract final class ThakkirniTheme {
  /// Kept for tests and any caller that still wants the default look.
  static ThemeData get light => fromPalette(sandPalette);
  static ThemeData get dark => fromPalette(nightPalette);

  static ThemeData fromPalette(ThakkirniPalette p) {
    final base = ColorScheme.fromSeed(seedColor: p.accent, brightness: p.brightness);
    final scheme = base.copyWith(
      primary: p.accent,
      onPrimary: p.onAccent,
      primaryContainer: p.card2,
      onPrimaryContainer: p.ink,
      secondary: p.accent2,
      onSecondary: p.isDark ? p.onAccent : Colors.white,
      secondaryContainer: p.card2,
      onSecondaryContainer: p.ink,
      tertiary: p.accent2,
      surface: p.card,
      onSurface: p.ink,
      onSurfaceVariant: p.inkMuted,
      surfaceContainerLowest: p.scaffold,
      surfaceContainerLow: p.card,
      surfaceContainer: p.card2,
      surfaceContainerHigh: p.card2,
      surfaceContainerHighest: p.card2,
      surfaceTint: Colors.transparent,
      outline: p.line,
      outlineVariant: p.line,
      error: p.isDark ? const Color(0xFFFFB4A0) : const Color(0xFFB3261E),
      onError: p.isDark ? const Color(0xFF3B0A02) : Colors.white,
      errorContainer: p.isDark ? const Color(0xFF5A2A1E) : const Color(0xFFF9DEDC),
      onErrorContainer: p.isDark ? const Color(0xFFFFDAD1) : const Color(0xFF410E0B),
      inverseSurface: p.ink,
      onInverseSurface: p.scaffold,
    );
    final text = ThemeData(brightness: p.brightness, useMaterial3: true)
        .textTheme
        .apply(bodyColor: p.ink, displayColor: p.ink);
    final shape16 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      textTheme: text,
      extensions: <ThemeExtension<dynamic>>[p],
      scaffoldBackgroundColor: p.scaffold,
      canvasColor: p.scaffold,
      dividerColor: p.line,
      dividerTheme: DividerThemeData(color: p.line, space: 1),
      iconTheme: IconThemeData(color: p.accent),
      primaryIconTheme: IconThemeData(color: p.accent),
      listTileTheme: ListTileThemeData(
        iconColor: p.accent,
        textColor: p.ink,
        subtitleTextStyle: TextStyle(color: p.inkMuted),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accent,
        selectionColor: p.accent.withValues(alpha: .25),
        selectionHandleColor: p.accent,
      ),
      cardTheme: CardThemeData(
        color: p.card,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.line, width: 1),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: p.scaffold,
        surfaceTintColor: Colors.transparent,
        foregroundColor: p.ink,
        iconTheme: IconThemeData(color: p.accent),
        titleTextStyle: TextStyle(color: p.ink, fontSize: 20, fontWeight: FontWeight.w700),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.nav,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.accent.withValues(alpha: .20),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          color: states.contains(WidgetState.selected) ? p.accent : p.inkMuted,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          fontSize: 11,
        )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? p.accent : p.inkMuted,
        )),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(color: p.ink, fontSize: 20, fontWeight: FontWeight.w700),
        contentTextStyle: TextStyle(color: p.ink, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.card,
        showDragHandle: true,
        dragHandleColor: p.line,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.ink,
        contentTextStyle: TextStyle(color: p.scaffold),
        actionTextColor: p.accent2,
        behavior: SnackBarBehavior.floating,
        shape: shape16,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.card,
        surfaceTintColor: Colors.transparent,
        textStyle: TextStyle(color: p.ink),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: TextStyle(color: p.ink),
        menuStyle: MenuStyle(backgroundColor: WidgetStatePropertyAll(p.card)),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: p.accent,
        unselectedLabelColor: p.inkMuted,
        indicatorColor: p.accent,
        dividerColor: p.line,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.card2,
        selectedColor: p.accent,
        secondarySelectedColor: p.accent,
        disabledColor: p.card2,
        side: BorderSide(color: p.line),
        labelStyle: TextStyle(color: p.ink),
        secondaryLabelStyle: TextStyle(color: p.onAccent),
        checkmarkColor: p.onAccent,
        shape: const StadiumBorder(),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? p.onAccent : p.inkMuted),
        trackColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? p.accent : p.card2),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? p.accent : p.line),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStatePropertyAll(p.accent)),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? p.accent : null),
        checkColor: WidgetStatePropertyAll(p.onAccent),
        side: BorderSide(color: p.inkMuted),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.accent,
        inactiveTrackColor: p.line,
        thumbColor: p.accent,
        overlayColor: p.accent.withValues(alpha: .15),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.card2,
        circularTrackColor: p.card2,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          shape: shape16,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          shape: shape16,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.accent,
          side: BorderSide(color: p.accent.withValues(alpha: .6)),
          shape: shape16,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: p.accent),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: p.accent),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        hintStyle: TextStyle(color: p.inkMuted),
        labelStyle: TextStyle(color: p.inkMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: p.accent, width: 1.6),
        ),
      ),
    );
  }
}
