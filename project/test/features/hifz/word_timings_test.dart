// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/hifz/word_timings.dart';

/// Word count of every ayah, taken from the Tanzil text the app ships.
Future<Map<String, int>> _appWordCounts() async {
  final xml = await rootBundle.loadString('assets/data/tanzil_uthmani_v1_1.xml');
  final counts = <String, int>{};
  var surah = 0;
  final re = RegExp(r'<sura index="(\d+)"|<aya index="(\d+)" text="([^"]*)"');
  for (final m in re.allMatches(xml)) {
    if (m.group(1) != null) {
      surah = int.parse(m.group(1)!);
    } else {
      final text = m.group(3)!.trim();
      counts['$surah:${m.group(2)}'] =
          text.isEmpty ? 0 : text.split(RegExp(r'\s+')).length;
    }
  }
  return counts;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('wordIndexAtMs', () {
    // Three words: 0-500, 500-900, 900-1400.
    const spans = [0, 500, 500, 900, 900, 1400];

    test('picks the word under the playhead', () {
      expect(wordIndexAtMs(spans, 0), 0);
      expect(wordIndexAtMs(spans, 499), 0);
      expect(wordIndexAtMs(spans, 500), 1);
      expect(wordIndexAtMs(spans, 899), 1);
      expect(wordIndexAtMs(spans, 900), 2);
    });

    test('stays on the nearest word outside the ayah', () {
      expect(wordIndexAtMs(spans, -50), 0);
      expect(wordIndexAtMs(spans, 99999), 2);
      expect(wordIndexAtMs(const [], 100), 0);
    });
  });

  group('bundled Sudais timings', () {
    test('cover every ayah and line up with the shipped text', () async {
      final counts = await _appWordCounts();
      expect(counts.length, 6236);

      for (final reciter in WordTimings.bundledReciters) {
      final timings = await WordTimings.loadFor(reciter);
      expect(timings, isNotNull, reason: 'asset missing for $reciter');
      expect(timings!.reciterId, reciter);

      var checked = 0;
      for (final entry in counts.entries) {
        final parts = entry.key.split(':');
        final spans = timings.spansFor(int.parse(parts[0]), int.parse(parts[1]));
        if (spans == null) continue; // one ayah per reciter may be missing upstream
        expect(spans.length, entry.value * 2,
            reason: 'word count differs at ${entry.key} ($reciter)');
        var last = -1;
        for (var i = 0; i < entry.value; i++) {
          final start = spans[i * 2];
          final end = spans[i * 2 + 1];
          expect(start >= 0 && end > start, isTrue,
              reason: 'bad span at ${entry.key} word $i');
          expect(start >= last, isTrue,
              reason: 'span goes backwards at ${entry.key} word $i');
          last = end;
        }
        checked++;
      }
      expect(checked, greaterThan(6230), reason: reciter);
      }
    });

    test('last word ends before the file could end', () async {
      final timings = await WordTimings.load();
      // 2:255 is the longest ayah in the Quran; its audio runs about a minute.
      final spans = timings!.spansFor(2, 255)!;
      expect(spans.length, 100);
      expect(spans.last, greaterThan(20000));
      expect(spans.last, lessThan(180000));
    });
  });
}
