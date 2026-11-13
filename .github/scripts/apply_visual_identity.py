#!/usr/bin/env python3
"""Apply the approved navy-and-ice visual identity to the extracted app source."""
from pathlib import Path

root = Path("project")
theme = root / "lib/core/theme/thakkirni_theme.dart"
logo = root / "assets/svg/thakkirni_logo.svg"

theme.write_text("""import 'package:flutter/material.dart';

abstract final class AppColors {
  // Keep legacy semantic names so existing feature widgets inherit the new identity.
  static const emerald = Color(0xFF0B1B2B);
  static const midEmerald = Color(0xFF142B40);
  static const turquoise = Color(0xFF24465F);
  static const gold = Color(0xFF9CCFE0);
  static const cream = Color(0xFFF3F8FB);
  static const midnight = Color(0xFF071321);
  static const darkCard = Color(0xFF102338);
  static const softGold = Color(0xFFC7E8F2);
  static const ice = Color(0xFFC7E8F2);
  static const iceBlue = Color(0xFFB9E2EF);
  static const iceMuted = Color(0xFF86BFD4);
}

abstract final class ThakkirniTheme {
  static ThemeData get light => _build(
        brightness: Brightness.light,
        scaffold: AppColors.cream,
        surface: Colors.white,
        primary: AppColors.emerald,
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
        indicatorColor: accent.withValues(alpha: .22),
        labelTextStyle: WidgetStateProperty.resolveWith((states) =>
            TextStyle(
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
""", encoding="utf-8")

logo.parent.mkdir(parents=True, exist_ok=True)
logo.write_text("""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" role="img" aria-labelledby="title desc">
  <title id="title">ذَكِّرْنِي</title>
  <desc id="desc">شعار ذَكِّرْنِي بخط عربي وهلال وسبحة متدلية بدرجات الأزرق الثلجي</desc>
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#18364F"/>
      <stop offset="1" stop-color="#071321"/>
    </linearGradient>
    <linearGradient id="ice" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#EAF8FC"/>
      <stop offset=".55" stop-color="#B9E2EF"/>
      <stop offset="1" stop-color="#75B5CD"/>
    </linearGradient>
  </defs>
  <rect x="12" y="12" width="488" height="488" rx="112" fill="url(#bg)"/>
  <rect x="24" y="24" width="464" height="464" rx="100" fill="none" stroke="#86BFD4" stroke-opacity=".42" stroke-width="3"/>
  <path d="M294 92a54 54 0 1 1-64-62 44 44 0 1 0 64 62Z" fill="url(#ice)"/>
  <path d="M256 128 C226 153 211 170 211 194" fill="none" stroke="url(#ice)" stroke-width="5" stroke-linecap="round"/>
  <g fill="url(#ice)" stroke="#EAF8FC" stroke-width="1">
    <circle cx="211" cy="207" r="8"/><circle cx="204" cy="228" r="8"/>
    <circle cx="205" cy="249" r="8"/><circle cx="216" cy="267" r="8"/>
    <circle cx="235" cy="278" r="8"/><circle cx="256" cy="281" r="8"/>
    <circle cx="277" cy="278" r="8"/><circle cx="296" cy="267" r="8"/>
  </g>
  <path d="M256 282v20" stroke="#B9E2EF" stroke-width="4" stroke-linecap="round"/>
  <circle cx="256" cy="309" r="7" fill="#EAF8FC"/>
  <text x="256" y="385" text-anchor="middle" fill="url(#ice)" font-family="Noto Naskh Arabic, Amiri, serif" font-size="67" font-weight="700">ذَكِّرْنِي</text>
  <path d="M142 414h228" stroke="#86BFD4" stroke-width="2" stroke-linecap="round" opacity=".75"/>
  <circle cx="126" cy="414" r="4" fill="#B9E2EF"/><circle cx="386" cy="414" r="4" fill="#B9E2EF"/>
</svg>
""", encoding="utf-8")
print("Applied navy/ice theme and updated Arabic logo with hanging tasbih.")
