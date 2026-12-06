// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/hifz/tajweed.dart';

void main() {
  group('rule mapping', () {
    test('every published rule lands in a legend group', () {
      const rules = [
        'ghunnah',
        'hamzat_wasl',
        'idghaam_ghunnah',
        'idghaam_mutajanisayn',
        'idghaam_mutaqaribayn',
        'idghaam_no_ghunnah',
        'idghaam_shafawi',
        'ikhfa',
        'ikhfa_shafawi',
        'iqlab',
        'lam_shamsiyyah',
        'madd_2',
        'madd_246',
        'madd_6',
        'madd_munfasil',
        'madd_muttasil',
        'qalqalah',
        'silent',
      ];
      for (final r in rules) {
        expect(tajweedGroup(_groupOf(r)), isNotNull, reason: r);
      }
    });

    test('madd variants share one colour family', () {
      expect(_groupOf('madd_2'), 'madd');
      expect(_groupOf('madd_6'), 'madd');
      expect(_groupOf('madd_muttasil'), 'madd');
    });

    test('letters that are not pronounced share the silent family', () {
      expect(_groupOf('hamzat_wasl'), 'silent');
      expect(_groupOf('lam_shamsiyyah'), 'silent');
      expect(_groupOf('silent'), 'silent');
    });

    test('the legend has one entry per family and no duplicates', () {
      final keys = [for (final g in kTajweedGroups) g.key];
      expect(keys.toSet().length, keys.length);
      expect(keys.length, 7);
    });
  });

  group('bundled annotations', () {
    late Map<String, dynamic> data;

    setUpAll(() {
      data = jsonDecode(
        File('assets/data/tajweed_annotations.json').readAsStringSync(),
      ) as Map<String, dynamic>;
    });

    test('cover all 6236 ayahs of the shipped text', () {
      final ayahs = data['ayahs'] as Map<String, dynamic>;
      expect(ayahs.length, 6236);
    });

    test('every annotation is a valid, non-empty range', () {
      final ayahs = data['ayahs'] as Map<String, dynamic>;
      var bad = 0;
      ayahs.forEach((key, value) {
        for (final item in value as List) {
          final start = item[0] as int;
          final end = item[1] as int;
          if (start < 0 || end <= start) bad++;
        }
      });
      expect(bad, 0);
    });

    test('al-Fatiha 1 has the expected rules at the basmala', () {
      final ayahs = data['ayahs'] as Map<String, dynamic>;
      final rules = data['rules'] as List;
      final runs = (ayahs['1:1'] as List).cast<List>();
      final names = [for (final r in runs) rules[r[2] as int]];
      expect(names, contains('hamzat_wasl'));
      expect(names, contains('lam_shamsiyyah'));
      expect(names, contains('madd_2'));
    });
  });
}

String _groupOf(String rule) =>
    tajweedGroupKeyForRule(rule) ?? '';
