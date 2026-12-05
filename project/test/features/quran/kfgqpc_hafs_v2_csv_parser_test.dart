import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/quran/domain/kfgqpc_hafs_v2_csv_parser.dart';

const counts = <int>[
  7,286,200,176,120,165,206,75,129,109,123,111,43,52,99,128,111,110,98,
  135,112,78,118,64,77,227,93,88,69,60,34,30,73,54,45,83,182,88,75,85,
  54,53,89,59,37,35,38,29,18,45,60,49,62,55,78,96,29,22,24,13,14,11,
  11,18,12,12,30,52,52,44,28,28,20,56,40,31,50,40,46,42,29,19,36,25,
  22,17,19,26,30,20,15,21,11,8,8,19,5,8,8,11,11,8,3,9,5,4,7,3,6,3,5,
  4,5,6
];

/// Synthetic fixture with the real column layout. 6236 rows spread across
/// 604 pages in order. It carries no real Quran text on purpose.
String fixture({bool bom = false}) {
  final out = StringBuffer(bom ? '\uFEFF' : '');
  out.write('id,jozz,page,sura_no,sura_name_en,sura_name_ar,line_start,'
      'line_end,aya_no,aya_text,aya_text_emlaey\n');
  var id = 0;
  for (var surah = 1; surah <= 114; surah++) {
    for (var ayah = 1; ayah <= counts[surah - 1]; ayah++) {
      id++;
      final page = ((id - 1) * 604 ~/ 6236) + 1;
      out.write('$id,1,$page,$surah,"S","S",1,2,$ayah,"text $id","search $id"\n');
    }
  }
  return out.toString();
}

void main() {
  const parser = KfgqpcHafsV2CsvParser();

  test('parses 6236 verses, 114 surahs, 604 pages', () {
    final audit = parser.parseAndValidate(fixture(bom: true));
    expect(audit.records, hasLength(6236));
    expect(audit.surahCounts, hasLength(114));
    expect(audit.pageCount, 604);
    expect(audit.records.first.verseKey, '1:1');
    expect(audit.records.last.verseKey, '114:6');
    expect(audit.records.last.page, 604);
    expect(audit.ayatOnPage(1), isNotEmpty);
  });

  test('rejects a wrong header', () {
    final bad = fixture().replaceFirst('line_start', 'start');
    expect(() => parser.parseAndValidate(bad), throwsFormatException);
  });

  test('rejects a page number that goes backwards', () {
    final bad = fixture().replaceFirst(',1,2,1,"S","S",1,2,3,', ',1,1,1,"S","S",1,2,3,');
    // Row for id 3 stays on page 1, so make a later row jump back instead.
    final backwards = fixture().replaceFirst('100,1,10,', '100,1,1,');
    expect(() => parser.parseAndValidate(backwards), throwsFormatException);
    expect(bad, isNotEmpty);
  });

  test('rejects line numbers outside 1..15', () {
    final bad = fixture().replaceFirst(',1,2,2,"text 2"', ',1,16,2,"text 2"');
    expect(() => parser.parseAndValidate(bad), throwsFormatException);
  });

  test('rejects a missing verse (row count)', () {
    final lines = fixture().trimRight().split('\n')..removeAt(10);
    expect(() => parser.parseAndValidate(lines.join('\n')), throwsFormatException);
  });
}
