// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'kfgqpc_hafs_v2_csv_parser.dart';

/// One segment of one printed line: the portion of a single ayah that
/// appears on that line.
class MushafLineSegment {
  const MushafLineSegment({
    required this.record,
    required this.text,
    required this.isAyahStart,
    required this.isAyahEnd,
  });

  final KfgqpcAyahRecord record;
  final String text;
  final bool isAyahStart;
  final bool isAyahEnd;
}

/// One printed line of a Mushaf page. Line numbers run 1..15.
/// Empty lines are the lines the printed edition reserves for surah
/// headers, basmalah separators and closing ornaments.
class MushafPageLine {
  const MushafPageLine({required this.lineNumber, required this.segments});

  final int lineNumber;
  final List<MushafLineSegment> segments;

  bool get isEmpty => segments.isEmpty;
}

/// A surah header position on a page: the line the printed edition reserves
/// for the surah name ornament.
class MushafSurahHeader {
  const MushafSurahHeader({
    required this.surah,
    required this.nameAr,
    required this.lineNumber,
  });

  final int surah;
  final String nameAr;
  final int lineNumber;
}

/// Read-only index over the KFGQPC Hafs v2.0 data (PROVISIONAL source, review
/// pending). Gives ayat per page, first page of each surah and juz, and names.
class MushafRepository {
  MushafRepository.fromRecords(List<KfgqpcAyahRecord> records)
      : records = List.unmodifiable(records) {
    final pageMap = <int, List<KfgqpcAyahRecord>>{};
    for (final r in records) {
      pageMap.putIfAbsent(r.page, () => <KfgqpcAyahRecord>[]).add(r);
      _surahFirstPage.putIfAbsent(r.surah, () => r.page);
      _juzFirstPage.putIfAbsent(r.juz, () => r.page);
      _surahNames.putIfAbsent(r.surah, () => r.surahNameAr);
    }
    _pages = pageMap;
  }

  static const String assetPath = 'assets/data/kfgqpc_hafs_v2/hafsData_v2-0.csv';
  static const int pageCount = 604;

  final List<KfgqpcAyahRecord> records;
  late final Map<int, List<KfgqpcAyahRecord>> _pages;
  final Map<int, int> _surahFirstPage = {};
  final Map<int, int> _juzFirstPage = {};
  final Map<int, String> _surahNames = {};

  static Future<MushafRepository>? _cached;

  /// Loads and validates the bundled CSV once. Throws if validation fails, so
  /// the reader never shows data that did not pass the strict checks.
  static Future<MushafRepository> load({AssetBundle? bundle}) {
    return _cached ??= _loadInternal(bundle ?? rootBundle);
  }

  static Future<MushafRepository> _loadInternal(AssetBundle bundle) async {
    final text = await bundle.loadString(assetPath);
    final audit = await compute(_parse, text);
    return MushafRepository.fromRecords(audit.records);
  }

  static KfgqpcHafsV2Audit _parse(String text) =>
      const KfgqpcHafsV2CsvParser().parseAndValidate(text);

  List<KfgqpcAyahRecord> ayatOnPage(int page) =>
      _pages[page] ?? const <KfgqpcAyahRecord>[];

  /// Page where [ayah] of [surah] starts, or the surah's first page when the
  /// ayah is not found.
  int pageOfAyah(int surah, int ayah) {
    for (final r in records) {
      if (r.surah == surah && r.ayah == ayah) return r.page;
    }
    return firstPageOfSurah(surah);
  }

  int firstPageOfSurah(int surah) => _surahFirstPage[surah] ?? 1;
  int firstPageOfJuz(int juz) => _juzFirstPage[juz] ?? 1;
  String surahName(int surah) => _surahNames[surah] ?? '';
  List<int> get surahNumbers => (_surahFirstPage.keys.toList()..sort());
  List<int> get juzNumbers => (_juzFirstPage.keys.toList()..sort());

  /// Name of the surah of the first ayah that starts on [page].
  String surahNameOnPage(int page) {
    final ayat = ayatOnPage(page);
    return ayat.isEmpty ? '' : ayat.first.surahNameAr;
  }

  int? juzOnPage(int page) {
    final ayat = ayatOnPage(page);
    return ayat.isEmpty ? null : ayat.first.juz;
  }

  /// Splits [text] into words without altering their content or order.
  static List<String> splitWords(String text) =>
      text.split(' ').where((w) => w.isNotEmpty).toList(growable: false);

  /// Distributes the words of [uthmani] across the recorded printed lines
  /// [lineStart]..[lineEnd]. The dataset records which lines an ayah
  /// occupies but not the exact intra-ayah break positions, so words are
  /// distributed in order, proportionally to their length. Every returned
  /// line holds at least one word, and reading the lines in order yields
  /// exactly the original words.
  static List<List<String>> distributeWords(
      String uthmani, int lineStart, int lineEnd) {
    final words = splitWords(uthmani);
    final span = lineEnd - lineStart + 1;
    if (span <= 1 || words.length <= 1) return [words];
    final total = words.fold<int>(0, (a, w) => a + w.length);
    final lines = List.generate(span, (_) => <String>[]);
    var wordIndex = 0;
    var cum = 0;
    for (var l = 0; l < span; l++) {
      final linesLeft = span - l;
      final maxHere = words.length - wordIndex - (linesLeft - 1);
      final target = total * (l + 1) / span;
      var placed = 0;
      while (placed < maxHere) {
        final w = words[wordIndex];
        if (placed > 0 && cum + w.length > target) break;
        lines[l].add(w);
        cum += w.length;
        wordIndex++;
        placed++;
      }
    }
    return lines;
  }

  /// Lines 1..15 of [page], each holding the portions of ayat printed on
  /// it. Ayahs start and end on their recorded lines; lines the printed
  /// edition reserves for ornaments come back with no segments.
  List<MushafPageLine> linesOnPage(int page) {
    final byLine = <int, List<MushafLineSegment>>{};
    for (final r in ayatOnPage(page)) {
      final parts = distributeWords(r.uthmani, r.lineStart, r.lineEnd);
      for (var i = 0; i < parts.length; i++) {
        if (parts[i].isEmpty) continue;
        byLine.putIfAbsent(r.lineStart + i, () => []).add(MushafLineSegment(
              record: r,
              text: parts[i].join(' '),
              isAyahStart: i == 0,
              isAyahEnd: i == parts.length - 1,
            ));
      }
    }
    return [
      for (var l = 1; l <= 15; l++)
        MushafPageLine(
          lineNumber: l,
          segments: List.unmodifiable(byLine[l] ?? const <MushafLineSegment>[]),
        ),
    ];
  }

  /// Surah headers to draw on [page]. The printed edition reserves one line
  /// for the surah name ornament directly above the surah's first ayah,
  /// plus one more line for the basmalah separator for every surah except
  /// Al-Fatihah (whose basmalah is ayah 1) and At-Tawbah (no basmalah).
  /// The basmalah line is never filled with text; only the header line is
  /// reported here.
  List<MushafSurahHeader> surahHeadersOnPage(int page) {
    final seen = <int>{};
    final headers = <MushafSurahHeader>[];
    for (final r in ayatOnPage(page)) {
      if (r.ayah != 1 || !seen.add(r.surah)) continue;
      final offset = (r.surah == 1 || r.surah == 9) ? 1 : 2;
      final line = r.lineStart - offset;
      if (line < 1) continue;
      headers.add(MushafSurahHeader(
          surah: r.surah, nameAr: r.surahNameAr, lineNumber: line));
    }
    return List.unmodifiable(headers);
  }
}
