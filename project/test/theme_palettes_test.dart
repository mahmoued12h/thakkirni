import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/core/theme/app_palettes.dart';
import 'package:thakkirni/core/theme/thakkirni_theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + .05) / (lo + .05);
}

void main() {
  test('three distinct themes exist', () {
    expect(allPalettes.map((p) => p.id).toSet().length, 3);
  });

  for (final p in allPalettes) {
    group(p.nameEn, () {
      test('text is readable on every surface it is drawn on', () {
        expect(_contrast(p.ink, p.scaffold), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.ink, p.card), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.ink, p.card2), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.inkMuted, p.scaffold), greaterThanOrEqualTo(3.0));
        expect(_contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.onHero, p.heroA), greaterThanOrEqualTo(4.5));
        expect(_contrast(p.onHero, p.heroB), greaterThanOrEqualTo(4.5));
      });

      test('theme data takes its colors from the palette', () {
        final t = ThakkirniTheme.fromPalette(p);
        expect(t.scaffoldBackgroundColor, p.scaffold);
        expect(t.colorScheme.surface, p.card);
        expect(t.colorScheme.primary, p.accent);
        expect(t.navigationBarTheme.backgroundColor, p.nav);
        expect(t.dialogTheme.backgroundColor, p.card);
        expect(t.bottomSheetTheme.backgroundColor, p.card);
        expect(t.extension<ThakkirniPalette>(), isNotNull);
        expect(t.brightness, p.brightness);
      });
    });
  }
}
