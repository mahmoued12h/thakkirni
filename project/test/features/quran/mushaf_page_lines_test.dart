import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/quran/domain/kfgqpc_hafs_v2_csv_parser.dart';
import 'package:thakkirni/features/quran/domain/mushaf_repository.dart';

KfgqpcAyahRecord rec(
  int id,
  int page,
  int surah,
  int ayah,
  int lineStart,
  int lineEnd,
  String text,
) =>
    KfgqpcAyahRecord(
      id: id,
      juz: 1,
      page: page,
      surah: surah,
      surahNameAr: 'سورة$surah',
      surahNameEn: 'S$surah',
      ayah: ayah,
      lineStart: lineStart,
      lineEnd: lineEnd,
      uthmani: text,
      searchText: 'بحث$id',
    );

void main() {
  group('distributeWords', () {
    test('single-line ayah keeps its words together', () {
      final parts = MushafRepository.distributeWords('واحد اثنان ثلاثة', 5, 5);
      expect(parts, [
        ['واحد', 'اثنان', 'ثلاثة']
      ]);
    });

    test('spans keep every word, in order, with no empty line', () {
      const text = 'أ ب ب ت ت ث ج ح خ د ذ ر ر ز س';
      final words = MushafRepository.splitWords(text);
      final parts = MushafRepository.distributeWords(text, 3, 6);
      expect(parts.length, 4);
      expect(parts.expand((p) => p).toList(), words);
      for (final part in parts) {
        expect(part, isNotEmpty);
      }
    });

    test('more lines than useful splits still fills every line', () {
      final parts = MushafRepository.distributeWords('aaaa bb cc dd', 1, 3);
      expect(parts.length, 3);
      for (final part in parts) {
        expect(part, isNotEmpty);
      }
      expect(parts.expand((p) => p).join(' '), 'aaaa bb cc dd');
    });
  });

  group('linesOnPage', () {
    final repo = MushafRepository.fromRecords([
      rec(1, 1, 1, 1, 2, 2, 'كلمة1 كلمة2'),
      rec(2, 1, 1, 2, 3, 4, 'أبجد هوز حطي كلمن'),
      rec(3, 2, 2, 1, 3, 3, 'افتتاح'),
    ]);

    test('returns exactly 15 lines with ayah segments on their own lines', () {
      final lines = repo.linesOnPage(1);
      expect(lines.length, 15);
      expect(lines.map((l) => l.lineNumber), List.generate(15, (i) => i + 1));
      expect(lines[0].isEmpty, isTrue); // line 1: ornament line
      expect(lines[1].segments.single.record.verseKey, '1:1');
      expect(lines[1].segments.single.isAyahStart, isTrue);
      expect(lines[1].segments.single.isAyahEnd, isTrue);
      // Ayah 1:2 spans lines 3-4 only.
      expect(lines[2].segments.single.record.verseKey, '1:2');
      expect(lines[3].segments.single.record.verseKey, '1:2');
      expect(lines[2].segments.single.isAyahStart, isTrue);
      expect(lines[2].segments.single.isAyahEnd, isFalse);
      expect(lines[3].segments.single.isAyahStart, isFalse);
      expect(lines[3].segments.single.isAyahEnd, isTrue);
      for (var l = 5; l <= 15; l++) {
        expect(lines[l - 1].isEmpty, isTrue, reason: 'line $l must be empty');
      }
    });

    test('split segments reassemble into the exact original words', () {
      final lines = repo.linesOnPage(1);
      final rebuilt = [
        ...MushafRepository.splitWords(lines[2].segments.single.text),
        ...MushafRepository.splitWords(lines[3].segments.single.text),
      ];
      expect(rebuilt, ['أبجد', 'هوز', 'حطي', 'كلمن']);
    });
  });

  group('surahHeadersOnPage', () {
    final repo = MushafRepository.fromRecords([
      rec(1, 1, 1, 1, 2, 2, 'افتتاح الفاتحة'), // Al-Fatihah: basmalah is ayah 1
      rec(2, 2, 2, 1, 3, 3, 'افتتاح البقرة'), // header + basmalah lines above
      rec(3, 3, 9, 1, 2, 2, 'افتتاح التوبة'), // no basmalah line
      rec(4, 4, 10, 5, 7, 8, 'وسط السورة'), // not an opening ayah
    ]);

    test('header line offsets follow the printed edition', () {
      expect(repo.surahHeadersOnPage(1).single.lineNumber, 1);
      expect(repo.surahHeadersOnPage(1).single.surah, 1);
      expect(repo.surahHeadersOnPage(2).single.lineNumber, 1);
      expect(repo.surahHeadersOnPage(3).single.lineNumber, 1);
      expect(repo.surahHeadersOnPage(3).single.surah, 9);
      expect(repo.surahHeadersOnPage(4), isEmpty);
    });
  });
}
