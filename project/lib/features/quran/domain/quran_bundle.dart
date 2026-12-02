// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:xml/xml.dart';

class QuranChapterData {
  const QuranChapterData({
    required this.number,
    required this.arabicName,
    required this.transliteratedName,
    required this.revelationPlace,
    required this.versesCount,
  });

  final int number;
  final String arabicName;
  final String transliteratedName;
  final String revelationPlace;
  final int versesCount;
}

class QuranAyahData {
  const QuranAyahData({
    required this.id,
    required this.chapterNumber,
    required this.ayahNumber,
    required this.textUthmani,
    this.pageNumber,
    this.juzNumber,
  });

  final int id;
  final int chapterNumber;
  final int ayahNumber;
  final String textUthmani;
  final int? pageNumber;
  final int? juzNumber;

  String get verseKey => '$chapterNumber:$ayahNumber';
}

/// Manifest supplied alongside a licensed offline bundle. The acquisition
/// script records a local digest; it is not a publisher-signed checksum. A named
/// editorial reviewer must approve the exact downloaded release before use.
class QuranBundleManifest {
  const QuranBundleManifest({
    required this.sourceId,
    required this.publisher,
    required this.edition,
    required this.license,
    required this.sourceUrl,
    required this.expectedSha256,
    required this.editorReviewed,
    this.reviewer,
  });

  final String sourceId;
  final String publisher;
  final String edition;
  final String license;
  final String sourceUrl;
  final String expectedSha256;
  final bool editorReviewed;
  final String? reviewer;
}

class QuranTafsirData {
  const QuranTafsirData({
    required this.entryId,
    required this.verseKey,
    required this.tafsirId,
    required this.tafsirName,
    required this.text,
  });

  final String entryId;
  final String verseKey;
  final String tafsirId;
  final String tafsirName;
  final String text;
}

class QuranBundle {
  const QuranBundle({
    required this.manifest,
    required this.chapters,
    required this.ayahs,
  });

  final QuranBundleManifest manifest;
  final List<QuranChapterData> chapters;
  final List<QuranAyahData> ayahs;

  /// Reads Tanzil's official XML export. Ayah text is taken directly from the
  /// XML `text` attribute; no Unicode normalization or diacritic processing is
  /// applied to the displayed text. The sidecar digest is an acquisition-time
  /// integrity fingerprint, not a publisher-signed checksum.
  factory QuranBundle.fromTanzilXml({
    required String xmlText,
    required Map<String, dynamic> publisherManifest,
    String? metadataXmlText,
    String? rawXmlSha256,
  }) {
    final rawExpectedHash = publisherManifest['raw_xml_sha256']?.toString();
    if (rawExpectedHash != null && rawExpectedHash.isNotEmpty) {
      final rawActualHash = rawXmlSha256 ?? sha256.convert(utf8.encode(xmlText)).toString();
      if (rawActualHash.toLowerCase() != rawExpectedHash.toLowerCase()) {
        throw const FormatException('Tanzil raw XML SHA-256 does not match the sidecar manifest.');
      }
    }
    final document = XmlDocument.parse(xmlText);
    final surahElements = document.findAllElements('sura').toList();
    final metadata = metadataXmlText == null ? null : XmlDocument.parse(metadataXmlText);
    final metadataSurahs = <int, XmlElement>{};
    if (metadata != null) {
      for (final element in metadata.findAllElements('sura')) {
        final index = int.tryParse(element.getAttribute('index') ?? '');
        if (index != null) metadataSurahs[index] = element;
      }
    }
    final pageBoundaries = <MapEntry<int, int>>[];
    final juzBoundaries = <MapEntry<int, int>>[];
    if (metadata != null) {
      final startIds = <int, int>{};
      var nextId = 1;
      for (var index = 0; index < surahElements.length; index++) {
        final surah = surahElements[index];
        final surahNumber = int.tryParse(surah.getAttribute('index') ?? '') ?? index + 1;
        startIds[surahNumber] = nextId;
        nextId += surah.findElements('aya').length;
      }
      List<MapEntry<int, int>> readBoundaries(String tag) {
        final result = <MapEntry<int, int>>[];
        for (final element in metadata.findAllElements(tag)) {
          final surah = int.tryParse(element.getAttribute('sura') ?? '');
          final ayah = int.tryParse(element.getAttribute('aya') ?? '');
          final number = int.tryParse(element.getAttribute('index') ?? '');
          final start = surah == null ? null : startIds[surah];
          if (start == null || ayah == null || number == null || ayah < 1) continue;
          result.add(MapEntry(start + ayah - 1, number));
        }
        result.sort((a, b) => a.key.compareTo(b.key));
        return result;
      }
      pageBoundaries.addAll(readBoundaries('page'));
      juzBoundaries.addAll(readBoundaries('juz'));
      bool validBoundaries(List<MapEntry<int, int>> boundaries, int expectedCount) {
        if (boundaries.length != expectedCount || boundaries.first.key != 1 ||
            boundaries.first.value != 1) return false;
        final indexes = boundaries.map((boundary) => boundary.value).toSet();
        if (indexes.length != expectedCount ||
            !indexes.containsAll(List.generate(expectedCount, (index) => index + 1))) return false;
        for (var index = 0; index < boundaries.length; index++) {
          if (boundaries[index].value != index + 1) return false;
          if (boundaries[index].key < 1 || boundaries[index].key > 6236) return false;
          if (index > 0 && boundaries[index].key <= boundaries[index - 1].key) return false;
        }
        return true;
      }
      if (!validBoundaries(pageBoundaries, 604) || !validBoundaries(juzBoundaries, 30)) {
        throw const FormatException('Tanzil metadata must contain valid ordered 604-page and 30-juz boundaries.');
      }
    }
    var pageCursor = 0;
    var juzCursor = 0;
    final chapters = <QuranChapterData>[];
    final ayahs = <QuranAyahData>[];
    var globalId = 0;

    for (var chapterIndex = 0; chapterIndex < surahElements.length; chapterIndex++) {
      final surah = surahElements[chapterIndex];
      final number = int.tryParse(surah.getAttribute('index') ?? '') ?? chapterIndex + 1;
      final metadataSurah = metadataSurahs[number];
      final arabicName = surah.getAttribute('name') ?? metadataSurah?.getAttribute('name');
      final transliteratedName = surah.getAttribute('tname') ?? metadataSurah?.getAttribute('tname');
      final revelationPlace = surah.getAttribute('type') ?? metadataSurah?.getAttribute('type');
      final ayaElements = surah.findElements('aya').toList();
      final metadataAyahCount = int.tryParse(metadataSurah?.getAttribute('ayas') ?? '');
      if (arabicName == null || transliteratedName == null || revelationPlace == null) {
        throw FormatException('Tanzil XML and metadata are missing required surah metadata for surah $number.');
      }
      chapters.add(QuranChapterData(
        number: number,
        arabicName: arabicName,
        transliteratedName: transliteratedName,
        revelationPlace: revelationPlace.toLowerCase().startsWith('mecc') ? 'makkah' : 'madinah',
        versesCount: int.tryParse(surah.getAttribute('ayas') ?? '') ??
            metadataAyahCount ?? ayaElements.length,
      ));
      for (var ayahIndex = 0; ayahIndex < ayaElements.length; ayahIndex++) {
        final element = ayaElements[ayahIndex];
        final ayahNumber = int.tryParse(element.getAttribute('index') ?? '') ?? ayahIndex + 1;
        final exactText = element.getAttribute('text');
        if (exactText == null || exactText.isEmpty) {
          throw FormatException('Tanzil XML has empty text at $number:$ayahNumber.');
        }
        globalId++;
        while (pageCursor + 1 < pageBoundaries.length &&
            pageBoundaries[pageCursor + 1].key <= globalId) {
          pageCursor++;
        }
        while (juzCursor + 1 < juzBoundaries.length &&
            juzBoundaries[juzCursor + 1].key <= globalId) {
          juzCursor++;
        }
        ayahs.add(QuranAyahData(
          id: globalId,
          chapterNumber: number,
          ayahNumber: ayahNumber,
          textUthmani: exactText,
          pageNumber: pageBoundaries.isEmpty ? null : pageBoundaries[pageCursor].value,
          juzNumber: juzBoundaries.isEmpty ? null : juzBoundaries[juzCursor].value,
        ));
      }
    }

    final expectedHash = publisherManifest['canonical_ayah_sha256']?.toString() ?? '';
    final manifest = QuranBundleManifest(
      sourceId: 'tanzil-uthmani-v1.1',
      publisher: publisherManifest['source']?.toString() ?? 'Tanzil Project',
      edition: publisherManifest['edition']?.toString() ?? 'Uthmani, Version 1.1',
      license: publisherManifest['license']?.toString() ??
          'Creative Commons Attribution 3.0; verbatim copies only; changing the text is not allowed.',
      sourceUrl: publisherManifest['source_url']?.toString() ??
          'https://tanzil.net/pub/download/index.php?quranType=uthmani&outType=xml',
      expectedSha256: expectedHash,
      editorReviewed: publisherManifest['editor_reviewed'] == true,
      reviewer: publisherManifest['reviewer']?.toString(),
    );
    return QuranBundle(manifest: manifest, chapters: chapters, ayahs: ayahs);
  }

  String get calculatedSha256 {
    final ordered = [...ayahs]..sort((a, b) => a.id.compareTo(b.id));
    final canonical = ordered
        .map((ayah) => '${ayah.id}\t${ayah.verseKey}\t${ayah.textUthmani}')
        .join('\n');
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  bool get checksumMatches =>
      calculatedSha256.toLowerCase() == manifest.expectedSha256.toLowerCase();

  bool get structuralCountsMatch =>
      chapters.length == 114 &&
      ayahs.length == 6236 &&
      chapters.map((c) => c.number).toSet().length == 114 &&
      chapters.map((c) => c.number).toSet().containsAll(List.generate(114, (i) => i + 1)) &&
      ayahs.map((a) => a.id).toSet().length == 6236 &&
      ayahs.map((a) => a.id).toSet().containsAll(List.generate(6236, (i) => i + 1)) &&
      ayahs.map((a) => a.verseKey).toSet().length == 6236 &&
      ayahs.every((a) => a.textUthmani.trim().isNotEmpty && a.chapterNumber >= 1 && a.chapterNumber <= 114 && a.ayahNumber >= 1) &&
      chapters.every((chapter) =>
          ayahs.where((ayah) => ayah.chapterNumber == chapter.number).length ==
          chapter.versesCount) &&
      chapters.every((chapter) {
        final numbers = ayahs.where((ayah) => ayah.chapterNumber == chapter.number)
            .map((ayah) => ayah.ayahNumber).toSet();
        return numbers.length == chapter.versesCount &&
            numbers.containsAll(List.generate(chapter.versesCount, (i) => i + 1));
      });

  bool get isPublishable =>
      checksumMatches &&
      structuralCountsMatch &&
      manifest.editorReviewed &&
      manifest.reviewer?.trim().isNotEmpty == true &&
      manifest.publisher.trim().isNotEmpty &&
      manifest.edition.trim().isNotEmpty &&
      manifest.license.trim().isNotEmpty &&
      manifest.sourceUrl.startsWith('https://');
}

/// Search normalization only affects the search index, never the stored Quran text.
String normalizeArabicSearch(String input) {
  return input
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
      .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll('ـ', '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
