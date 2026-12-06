// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/hifz/word_timing.dart';

void main() {
  group('wordBoundaries', () {
    test('empty ayah gives a single boundary at 1.0', () {
      expect(wordBoundaries(const []), const [1.0]);
    });

    test('ends at 1.0 and never goes backwards', () {
      final b = wordBoundaries('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'.split(' '));
      expect(b.length, 4);
      expect(b.last, 1.0);
      for (var i = 1; i < b.length; i++) {
        expect(b[i], greaterThan(b[i - 1]));
      }
    });

    test('a longer word gets a larger share of the ayah', () {
      final b = wordBoundaries(['من', 'الرحمن']);
      expect(b.first, lessThan(0.5));
      expect(b.last, 1.0);
    });

    test('diacritics do not add weight', () {
      final plain = wordBoundaries(['الرحمن', 'الرحيم']);
      final marked = wordBoundaries(['الرَّحْمَٰن', 'الرَّحِيم']);
      expect(marked.first, closeTo(plain.first, 0.0001));
    });
  });

  group('wordIndexAt', () {
    final b = wordBoundaries(['أ', 'ب', 'ج', 'د']);

    test('starts on the first word', () {
      expect(wordIndexAt(b, 0), 0);
      expect(wordIndexAt(b, 0.01), 0);
    });

    test('walks forward with progress', () {
      expect(wordIndexAt(b, 0.3), 1);
      expect(wordIndexAt(b, 0.6), 2);
    });

    test('clamps at both ends', () {
      expect(wordIndexAt(b, 1.0), 3);
      expect(wordIndexAt(b, 4.2), 3);
      expect(wordIndexAt(b, -1), 0);
    });

    test('empty boundaries stay on word zero', () {
      expect(wordIndexAt(const [], 0.5), 0);
    });
  });
}
