import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/search/engine/smart_search.dart';

/// Reads the bundled Tanzil Uthmani XML, the same Quran text the app uses.
List<SearchDoc> quranDocs() {
  final xml = File('assets/data/tanzil_uthmani_v1_1.xml').readAsStringSync();
  final docs = <SearchDoc>[];
  final suraRe = RegExp(r'<sura index="(\d+)"[^>]*>(.*?)</sura>', dotAll: true);
  final ayaRe = RegExp(r'<aya index="(\d+)" text="([^"]*)"');
  for (final s in suraRe.allMatches(xml)) {
    for (final a in ayaRe.allMatches(s.group(2)!)) {
      docs.add(SearchDoc(id: '${s.group(1)}:${a.group(1)}', text: a.group(2)!));
    }
  }
  return docs;
}

void main() {
  final docs = quranDocs();
  final index = SmartSearchIndex(docs);

  List<String> top(String q, [int n = 10]) => index.search(q, limit: n).map((h) => h.doc.id).toList();

  test('the whole Quran is indexed', () {
    expect(docs.length, 6236);
  });

  test('topic words find the right ayat in spite of Uthmani spelling', () {
    expect(top('الربا'), containsAll(['2:275', '2:276', '3:130']));
    expect(top('ربا'), containsAll(['2:275', '2:276']));
    expect(top('المنافقين', 15), containsAll(['9:67', '33:73']));
    expect(top('الصلاة', 20), contains('2:45'));
  });

  test('request words like "ayat about" are ignored', () {
    expect(top('ايات عن المنافقين', 5), top('المنافقين', 5));
  });

  test('topic aliases: typing one word also finds the related word', () {
    expect(top('نار جهنم').first, '52:13');
    expect(top('القبر', 20), containsAll(['82:4', '100:9']));
  });

  test('misspelling still finds the verses and offers a suggestion', () {
    expect(top('الربواا'), containsAll(['2:275', '2:276']));
    expect(index.didYouMean('منافقيين'), 'منافقون');
    expect(index.didYouMean('الربا'), isNull);
  });

  test('exact phrase search keeps the exact verse first', () {
    expect(top('بسم الله الرحمن الرحيم').first, '1:1');
  });

  test('empty and stop-word-only queries are safe', () {
    expect(index.search('   '), isEmpty);
    expect(index.search('عن في'), isA<List<SearchHit>>());
  });
}
