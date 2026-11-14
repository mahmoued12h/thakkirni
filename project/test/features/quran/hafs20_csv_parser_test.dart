import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/quran/domain/hafs20_csv_parser.dart';

const counts = <int>[
  7,286,200,176,120,165,206,75,129,109,123,111,43,52,99,128,111,110,98,
  135,112,78,118,64,77,227,93,88,69,60,34,30,73,54,45,83,182,88,75,85,
  54,53,89,59,37,35,38,29,18,45,60,49,62,55,78,96,29,22,24,13,14,11,
  11,18,12,12,30,52,52,44,28,28,20,56,40,31,50,40,46,42,29,19,36,25,
  22,17,19,26,30,20,15,21,11,8,8,19,5,8,8,11,11,8,3,9,5,4,7,3,6,3,5,
  4,5,6
];

String fixture({bool bom = false, bool crlf = false}) {
  final newline = crlf ? '\r\n' : '\n';
  final out = StringBuffer(bom ? '\uFEFF' : '');
  out.write('id,sura,aya,uthmani$newline');
  var id = 0;
  for (var surah = 1; surah <= 114; surah++) {
    for (var ayah = 1; ayah <= counts[surah - 1]; ayah++) {
      id++;
      final text = id == 1 ? 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ' : 'نَصٌّ';
      out.write('$id,$surah,$ayah,"$text"$newline');
    }
  }
  return out.toString();
}

void main() {
  const parser = Hafs20AyahCsvParser();

  test('parses 6236 verses across the canonical 114 surah counts', () {
    final audit = parser.parseAndValidate(fixture(bom: true, crlf: true));
    expect(audit.records, hasLength(6236));
    expect(audit.surahCounts, hasLength(114));
    expect(audit.records.first.uthmani, 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ');
    expect(audit.records.first.verseKey, '1:1');
    expect(audit.records.last.verseKey, '114:6');
    expect(audit.uniqueCodePoints, greaterThan(1));
  });

  test('rejects duplicate verse keys', () {
    final valid = fixture();
    final malformed = valid.replaceFirst('2,1,2,', '2,1,1,');
    expect(() => parser.parseAndValidate(malformed), throwsFormatException);
  });

  test('rejects a non-sequential record id', () {
    final valid = fixture();
    final malformed = valid.replaceFirst('2,1,2,', '99,1,2,');
    expect(() => parser.parseAndValidate(malformed), throwsFormatException);
  });

  test('rejects incomplete or altered surah counts', () {
    final valid = fixture();
    final malformed = valid.replaceFirst('7,1,7,', '7,1,8,');
    expect(() => parser.parseAndValidate(malformed), throwsFormatException);
  });
}
