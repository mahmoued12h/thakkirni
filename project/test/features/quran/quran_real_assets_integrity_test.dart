import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/quran/domain/hafs20_csv_parser.dart';
import 'package:thakkirni/features/quran/domain/quran_bundle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('real bundled Tanzil Uthmani v1.1 asset matches its pinned manifest', () async {
    final xmlData = await rootBundle.load('assets/data/tanzil_uthmani_v1_1.xml');
    final xmlBytes = xmlData.buffer.asUint8List(
      xmlData.offsetInBytes,
      xmlData.lengthInBytes,
    );
    final metadataData = await rootBundle.load('assets/data/tanzil_quran_metadata.xml');
    final metadataBytes = metadataData.buffer.asUint8List(
      metadataData.offsetInBytes,
      metadataData.lengthInBytes,
    );
    final manifest = jsonDecode(
      await rootBundle.loadString('assets/data/tanzil_manifest.json'),
    ) as Map<String, dynamic>;

    expect(sha256.convert(xmlBytes).toString(), manifest['raw_xml_sha256']);
    expect(sha256.convert(metadataBytes).toString(), manifest['metadata_sha256']);

    final bundle = QuranBundle.fromTanzilXml(
      xmlText: utf8.decode(xmlBytes),
      rawXmlSha256: sha256.convert(xmlBytes).toString(),
      metadataXmlText: utf8.decode(metadataBytes),
      publisherManifest: manifest,
    );

    expect(bundle.structuralCountsMatch, isTrue);
    expect(bundle.checksumMatches, isTrue);
    expect(bundle.chapters, hasLength(114));
    expect(bundle.ayahs, hasLength(6236));
    expect(bundle.ayahs.first.verseKey, '1:1');
    expect(bundle.ayahs.last.verseKey, '114:6');
    expect(bundle.ayahs.every((ayah) =>
      ayah.pageNumber != null && ayah.pageNumber! >= 1 && ayah.pageNumber! <= 604
    ), isTrue);
    expect(bundle.ayahs.every((ayah) =>
      ayah.juzNumber != null && ayah.juzNumber! >= 1 && ayah.juzNumber! <= 30
    ), isTrue);

    // Integrity verification is not a substitute for a named human review.
    expect(bundle.manifest.editorReviewed, isFalse);
    expect(bundle.isPublishable, isFalse);
  });

  test('real bundled Hafs 20 text has complete ordered verse coverage', () async {
    final csv = await rootBundle.loadString('assets/data/hafs20/Quran_text.csv');
    final audit = const Hafs20AyahCsvParser().parseAndValidate(csv);

    expect(audit.records, hasLength(6236));
    expect(audit.surahCounts, hasLength(114));
    expect(audit.records.first.verseKey, '1:1');
    expect(audit.records.last.verseKey, '114:6');
    expect(audit.uniqueCodePoints, greaterThan(0));
  });
}
