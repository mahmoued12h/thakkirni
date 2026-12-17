// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/hifz/tasmi_align.dart';

void main() {
  group('normalizeArabic', () {
    test('drops diacritics and recitation marks', () {
      expect(normalizeArabic('بِسْمِ اللَّهِ'), 'بسم الله');
    });

    test('unifies alef, ya and ta marbuta', () {
      expect(normalizeArabic('أَنَامُ'), normalizeArabic('انام'));
      expect(normalizeArabic('هدى'), normalizeArabic('هدي'));
      expect(normalizeArabic('رحمة'), normalizeArabic('رحمه'));
    });

    test('drops punctuation and collapses spaces', () {
      expect(normalizeArabic('قَالَ  يَا  ﴿١﴾'), 'قال يا');
    });

    test('keeps the words of a real ayah intact', () {
      final words = tasmiWords('الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ');
      expect(words.length, 4);
    });
  });

  group('alignTasmi', () {
    const ayah = ['الحمد', 'لله', 'رب', 'العالمين'];

    test('all words heard correctly', () {
      final r = alignTasmi(ayah, ['الحمد', 'لله', 'رب', 'العالمين']);
      expect(r.matched, 4);
      expect(r.missed, 0);
      expect(r.wrong, 0);
      expect(r.extra, 0);
      expect(r.accuracy, 1.0);
      expect(r.words.every((w) => w.status == TasmiStatus.matched), isTrue);
    });

    test('a skipped word is reported as missed, the rest stay aligned', () {
      final r = alignTasmi(ayah, ['الحمد', 'رب', 'العالمين']);
      expect(r.matched, 3);
      expect(r.missed, 1);
      expect(r.words[1].expected, 'لله');
      expect(r.words[1].status, TasmiStatus.missed);
    });

    test('a different word is reported as wrong and shows what was heard', () {
      final r = alignTasmi(ayah, ['الحمد', 'لنا', 'رب', 'العالمين']);
      expect(r.wrong, 1);
      expect(r.matched, 3);
      final wrong = r.words.firstWhere((w) => w.status == TasmiStatus.wrong);
      expect(wrong.expected, 'لله');
      expect(wrong.heard, 'لنا');
    });

    test('a repeated word counts as extra, not as a mistake in the text', () {
      final r = alignTasmi(ayah, ['الحمد', 'الحمد', 'لله', 'رب', 'العالمين']);
      expect(r.extra, 1);
      expect(r.matched, 4);
      expect(r.missed, 0);
    });

    test('nothing heard means everything missed', () {
      final r = alignTasmi(ayah, const []);
      expect(r.matched, 0);
      expect(r.missed, 4);
      expect(r.accuracy, 0);
    });

    test('diacritics in the text do not break the match', () {
      final r = alignTasmi(
        ['الْحَمْدُ', 'لِلَّهِ', 'رَبِّ', 'الْعَالَمِينَ'],
        ['الحمد', 'لله', 'رب', 'العالمين'],
      );
      expect(r.matched, 4);
      expect(r.words.every((w) => w.status == TasmiStatus.matched), isTrue);
    });

    test('words stay in the ayah order in the result', () {
      final r = alignTasmi(ayah, ['الحمد', 'رب', 'العالمين']);
      expect([for (final w in r.words) w.expected], ayah);
    });

    test('a word one letter off counts as matched, not wrong', () {
      // The recogniser drops or swaps a letter far more often than a person
      // mispronounces a whole word.
      final r = alignTasmi(['وَلَا', 'نَوْمُهُ'], ['ولا', 'نومه']);
      expect(r.matched, 2);
      expect(r.wrong, 0);
      final r2 = alignTasmi(['وَلَا', 'نَوْمُهُ'], ['ولا', 'نوم']);
      expect(r2.matched, 2);
      expect(r2.wrong, 0);
    });

    test('a genuinely different word is still flagged', () {
      final r = alignTasmi(['وَلَا', 'نَوْمُهُ'], ['ولا', 'نارهم']);
      expect(r.wrong, 1);
    });
  });
}
