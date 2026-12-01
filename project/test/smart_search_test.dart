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

  // Ayah typed with mistakes: found by search or by the nearest-ayah fallback.
  bool finds(String q, String id) =>
      top(q, 5).contains(id) || index.nearestDocs(q, limit: 5).any((h) => h.doc.id == id);

  test('misspelt, spaced and dialect-spelt ayat still find the right ayah', () {
    const cases = {
      'الحمد لله رب العالمن': '1:2',
      'الحمدلله رب العالمين': '1:2',
      'اياك نعبد و اياك نستعين': '1:5',
      'قل هو الله احد': '112:1',
      'الله لا اله الا هوا الحي القيوم': '2:255',
      'ان الله مع الصبرين': '2:153',
      'ولا تقربو الزنا': '17:32',
      'وما خلقت الجن والانس الا ليعبدوني': '51:56',
      'زلك الكتاب لا ريب فيه': '2:2',
      'يأيها الذين آمنو كتب عليكم الصيام': '2:183',
      'ربنا اتنا في الدنيا حسنه': '2:201',
      'قل اعوز برب الفلق': '113:1',
      'انا اعطينك الكوثر': '108:1',
    };
    cases.forEach((q, id) => expect(finds(q, id), isTrue, reason: q));
  });

  test('did you mean offers several options and stays quiet for good words', () {
    expect(index.suggestions('قل اعوز برب الفلق').first, 'قل اعوذ برب الفلق');
    expect(index.suggestions('الربا'), isEmpty);
    expect(index.nearestDocs('xyz'), isEmpty);
  });
}
