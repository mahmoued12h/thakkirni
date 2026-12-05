import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/quran/domain/kfgqpc_hafs_v2_csv_parser.dart';
import 'package:thakkirni/features/quran/domain/mushaf_repository.dart';

KfgqpcAyahRecord rec(int id, int juz, int page, int surah, int ayah) =>
    KfgqpcAyahRecord(
      id: id, juz: juz, page: page, surah: surah,
      surahNameAr: 'سورة$surah', surahNameEn: 'S$surah',
      ayah: ayah, lineStart: 1, lineEnd: 2,
      uthmani: 'نص$id', searchText: 'بحث$id',
    );

void main() {
  final repo = MushafRepository.fromRecords([
    rec(1, 1, 1, 1, 1),
    rec(2, 1, 1, 1, 2),
    rec(3, 1, 2, 2, 1),
    rec(4, 2, 3, 2, 142),
  ]);

  test('groups ayat by page in order', () {
    expect(repo.ayatOnPage(1).map((r) => r.verseKey), ['1:1', '1:2']);
    expect(repo.ayatOnPage(99), isEmpty);
  });

  test('first page of surah and juz', () {
    expect(repo.firstPageOfSurah(2), 2);
    expect(repo.firstPageOfJuz(2), 3);
    expect(repo.firstPageOfSurah(77), 1); // unknown falls back to page 1
  });

  test('names and page header helpers', () {
    expect(repo.surahName(2), 'سورة2');
    expect(repo.surahNameOnPage(3), 'سورة2');
    expect(repo.juzOnPage(3), 2);
    expect(repo.juzOnPage(500), isNull);
    expect(repo.surahNumbers, [1, 2]);
  });
}
