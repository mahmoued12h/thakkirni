import 'package:flutter/material.dart';

/// The three complete app themes. Every screen takes its colors from the
/// active palette (through the colorScheme or the [ThakkirniPalette] theme
/// extension), so no screen keeps a hardcoded brown or white area.
enum AppThemeId { sand, night, garden }

@immutable
class ThakkirniPalette extends ThemeExtension<ThakkirniPalette> {
  const ThakkirniPalette({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.brightness,
    required this.scaffold,
    required this.scaffold2,
    required this.card,
    required this.card2,
    required this.ink,
    required this.inkMuted,
    required this.accent,
    required this.accent2,
    required this.onAccent,
    required this.line,
    required this.nav,
    required this.heroA,
    required this.heroB,
    required this.onHero,
  });

  final AppThemeId id;
  final String nameAr;
  final String nameEn;
  final Brightness brightness;
  final Color scaffold;
  final Color scaffold2;
  final Color card;
  final Color card2;
  final Color ink;
  final Color inkMuted;
  final Color accent;
  final Color accent2;
  final Color onAccent;
  final Color line;
  final Color nav;

  /// Large feature surfaces (next prayer, tasbih, shortcut tiles).
  final Color heroA;
  final Color heroB;

  /// Text and icons drawn on a hero surface.
  final Color onHero;

  Color get onHeroMuted => onHero.withValues(alpha: .78);
  Color get onHeroFaint => onHero.withValues(alpha: .24);
  bool get isDark => brightness == Brightness.dark;
  LinearGradient get heroGradient => LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [heroA, heroB],
      );

  @override
  ThakkirniPalette copyWith({Color? accent}) => ThakkirniPalette(
        id: id, nameAr: nameAr, nameEn: nameEn, brightness: brightness,
        scaffold: scaffold, scaffold2: scaffold2, card: card, card2: card2,
        ink: ink, inkMuted: inkMuted, accent: accent ?? this.accent,
        accent2: accent2, onAccent: onAccent, line: line, nav: nav,
        heroA: heroA, heroB: heroB, onHero: onHero,
      );

  @override
  ThakkirniPalette lerp(ThemeExtension<ThakkirniPalette>? other, double t) =>
      t < .5 ? this : (other as ThakkirniPalette? ?? this);
}

const sandPalette = ThakkirniPalette(
  id: AppThemeId.sand,
  nameAr: 'رمل وقهوة',
  nameEn: 'Sand & Coffee',
  brightness: Brightness.light,
  scaffold: Color(0xFFFAF3E3),
  scaffold2: Color(0xFFF3E6CC),
  card: Color(0xFFFFFCF5),
  card2: Color(0xFFF6E9D0),
  ink: Color(0xFF3E2A1E),
  inkMuted: Color(0xFF7A6552),
  accent: Color(0xFF9A6B1E),
  accent2: Color(0xFFC0774F),
  onAccent: Color(0xFFFFFFFF),
  line: Color(0xFFE0CDA6),
  nav: Color(0xFFFFFBF2),
  heroA: Color(0xFF9A6819),
  heroB: Color(0xFF7A4F12),
  onHero: Color(0xFFFFFFFF),
);

const nightPalette = ThakkirniPalette(
  id: AppThemeId.night,
  nameAr: 'ليل ذهبي',
  nameEn: 'Night Gold',
  brightness: Brightness.dark,
  scaffold: Color(0xFF17120E),
  scaffold2: Color(0xFF221A14),
  card: Color(0xFF2A211A),
  card2: Color(0xFF33281F),
  ink: Color(0xFFF5E9D2),
  inkMuted: Color(0xFFB9A68A),
  accent: Color(0xFFE0B650),
  accent2: Color(0xFFD98B5F),
  onAccent: Color(0xFF1B1611),
  line: Color(0xFF4A3B2B),
  nav: Color(0xFF1F1812),
  heroA: Color(0xFFE0B650),
  heroB: Color(0xFFC99A3A),
  onHero: Color(0xFF1B1611),
);

const gardenPalette = ThakkirniPalette(
  id: AppThemeId.garden,
  nameAr: 'حديقة وزيتون',
  nameEn: 'Olive Garden',
  brightness: Brightness.light,
  scaffold: Color(0xFFF6F2E4),
  scaffold2: Color(0xFFE6EBD3),
  card: Color(0xFFFFFEF8),
  card2: Color(0xFFDBE5C2),
  ink: Color(0xFF2F3A26),
  inkMuted: Color(0xFF66724F),
  accent: Color(0xFF5E7F3E),
  accent2: Color(0xFFC46F17),
  onAccent: Color(0xFFFFFFFF),
  line: Color(0xFFD3DBB8),
  nav: Color(0xFFFBF9EE),
  heroA: Color(0xFF5E7F3E),
  heroB: Color(0xFF466A2C),
  onHero: Color(0xFFFFFFFF),
);

const allPalettes = <ThakkirniPalette>[sandPalette, nightPalette, gardenPalette];

ThakkirniPalette paletteFor(AppThemeId id) =>
    allPalettes.firstWhere((p) => p.id == id);

extension PaletteContext on BuildContext {
  /// The active palette. Falls back to sand if the extension is missing.
  ThakkirniPalette get pal =>
      Theme.of(this).extension<ThakkirniPalette>() ?? sandPalette;
}
