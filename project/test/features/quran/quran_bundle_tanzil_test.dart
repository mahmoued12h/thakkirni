import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/quran/domain/quran_bundle.dart';

const counts = <int>[
  7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128,
  111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73,
  54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60,
  49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52,
  44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19,
  26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3,
  6, 3, 5, 4, 5, 6,
];

void main() {
  test('Tanzil XML factory preserves ayah text and enforces review gate', () {
    final xml = StringBuffer('<quran>');
    final canonicalLines = <String>[];
    final verseLocations = <int, String>{};
    var id = 0;
    for (var surah = 1; surah <= counts.length; surah++) {
      xml.write('<sura index="$surah" name="سورة" tname="Surah" type="Meccan" ayas="${counts[surah - 1]}">');
      for (var ayah = 1; ayah <= counts[surah - 1]; ayah++) {
        id++;
        const exactText = 'نَصٌّ عُثْمَانِيٌّ';
        xml.write('<aya index="$ayah" text="$exactText"/>');
        canonicalLines.add('$id\t$surah:$ayah\t$exactText');
        verseLocations[id] = '$surah:$ayah';
      }
      xml.write('</sura>');
    }
    xml.write('</quran>');
    final digest = sha256.convert(utf8.encode(canonicalLines.join('\n'))).toString();
    String locationAt(int globalId) => verseLocations[globalId]!;
    final metadata = StringBuffer('<quran-data><pages>');
    for (var page = 1; page <= 604; page++) {
      final globalId = (((page - 1) * 6235) / 603).floor() + 1;
      final location = locationAt(globalId).split(':');
      metadata.write('<page index=\"$page\" sura=\"${location[0]}\" aya=\"${location[1]}\"/>');
    }
    metadata.write('</pages><ajza>');
    for (var juz = 1; juz <= 30; juz++) {
      final globalId = (((juz - 1) * 6235) / 29).floor() + 1;
      final location = locationAt(globalId).split(':');
      metadata.write('<juz index=\"$juz\" sura=\"${location[0]}\" aya=\"${location[1]}\"/>');
    }
    metadata.write('</ajza></quran-data>');
    final bundle = QuranBundle.fromTanzilXml(
      xmlText: xml.toString(),
      metadataXmlText: metadata.toString(),
      publisherManifest: {
        'source': 'Tanzil Project',
        'edition': 'Uthmani, Version 1.1',
        'license': 'CC BY 3.0',
        'source_url': 'https://tanzil.net/download/',
        'canonical_ayah_sha256': digest,
        'editor_reviewed': false,
      },
    );

    expect(bundle.structuralCountsMatch, isTrue);
    expect(bundle.checksumMatches, isTrue);
    expect(bundle.isPublishable, isFalse);
    expect(bundle.ayahs.first.textUthmani, 'نَصٌّ عُثْمَانِيٌّ');
    expect(bundle.ayahs.last.verseKey, '114:6');
    expect(bundle.ayahs.first.pageNumber, 1);
    expect(bundle.ayahs.first.juzNumber, 1);
    expect(bundle.ayahs.last.pageNumber, 604);
    expect(bundle.ayahs.last.juzNumber, 30);
  });
}
