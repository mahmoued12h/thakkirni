// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:collection';

/// Parser for the King Fahd Complex "Uthmanic Hafs" developer CSV
/// (UthmanicHafs_v2-0, hafsData_v2-0.csv). Text is kept exactly as published.
/// PROVISIONAL SOURCE: the file came from an unofficial mirror; see
/// assets/data/KFGQPC_HAFS_V2_PROVISIONAL_NOTICE.txt. Isolated: never writes
/// to the app Quran database and never sets any review flag.
class KfgqpcAyahRecord {
  const KfgqpcAyahRecord({
    required this.id,
    required this.juz,
    required this.page,
    required this.surah,
    required this.surahNameAr,
    required this.surahNameEn,
    required this.ayah,
    required this.lineStart,
    required this.lineEnd,
    required this.uthmani,
    required this.searchText,
  });

  final int id;
  final int juz;
  final int page;
  final int surah;
  final String surahNameAr;
  final String surahNameEn;
  final int ayah;
  final int lineStart;
  final int lineEnd;
  final String uthmani;
  final String searchText;

  String get verseKey => '$surah:$ayah';
}

class KfgqpcHafsV2Audit {
  const KfgqpcHafsV2Audit({
    required this.records,
    required this.surahCounts,
    required this.pageCount,
  });

  final List<KfgqpcAyahRecord> records;
  final Map<int, int> surahCounts;
  final int pageCount;

  /// Ayat that start on [page], in order.
  List<KfgqpcAyahRecord> ayatOnPage(int page) =>
      records.where((r) => r.page == page).toList(growable: false);
}

class KfgqpcHafsV2CsvParser {
  const KfgqpcHafsV2CsvParser();

  static const _header = [
    'id', 'jozz', 'page', 'sura_no', 'sura_name_en', 'sura_name_ar',
    'line_start', 'line_end', 'aya_no', 'aya_text', 'aya_text_emlaey',
  ];

  static const _surahAyahCounts = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99,
    128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60,
    34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35,
    38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11,
    11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40,
    46, 42, 29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8,
    8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6
  ];

  KfgqpcHafsV2Audit parseAndValidate(String source) {
    final rows = _decodeCsv(source);
    if (rows.isEmpty) throw const FormatException('KFGQPC CSV is empty.');
    final header = rows.first.map((h) => h.trim().toLowerCase()).toList();
    if (header.length != _header.length ||
        header.join('|') != _header.join('|')) {
      throw const FormatException('Unexpected KFGQPC CSV header.');
    }

    final records = <KfgqpcAyahRecord>[];
    final counts = <int, int>{};
    final pages = HashSet<int>();
    var previousPage = 0;
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      final line = i + 1;
      if (row.length != _header.length) {
        throw FormatException('Invalid column count on CSV row $line.');
      }
      final id = int.tryParse(row[0]);
      final juz = int.tryParse(row[1]);
      final page = int.tryParse(row[2]);
      final surah = int.tryParse(row[3]);
      final lineStart = int.tryParse(row[6]);
      final lineEnd = int.tryParse(row[7]);
      final ayah = int.tryParse(row[8]);
      final text = row[9];
      final search = row[10];
      if (id == null || juz == null || page == null || surah == null ||
          lineStart == null || lineEnd == null || ayah == null ||
          juz < 1 || juz > 30 || page < 1 || page > 604 ||
          surah < 1 || surah > 114 || ayah < 1 ||
          lineStart < 1 || lineEnd > 15 || lineStart > lineEnd ||
          text.trim().isEmpty || search.trim().isEmpty) {
        throw FormatException('Invalid Quran record on CSV row $line.');
      }
      if (id != records.length + 1) {
        throw FormatException('Non-sequential record ID at CSV row $line.');
      }
      if (page < previousPage) {
        throw FormatException('Page number goes backwards at CSV row $line.');
      }
      previousPage = page;
      pages.add(page);
      counts.update(surah, (c) => c + 1, ifAbsent: () => 1);
      records.add(KfgqpcAyahRecord(
        id: id, juz: juz, page: page, surah: surah,
        surahNameAr: row[5], surahNameEn: row[4], ayah: ayah,
        lineStart: lineStart, lineEnd: lineEnd,
        uthmani: text, searchText: search,
      ));
    }

    if (records.length != 6236 || counts.length != 114) {
      throw FormatException(
        'KFGQPC data must contain 6236 ayahs across 114 surahs; '
        'found ${records.length} across ${counts.length}.',
      );
    }
    if (pages.length != 604) {
      throw FormatException('Expected 604 pages, found ${pages.length}.');
    }
    var index = 0;
    for (var surah = 1; surah <= 114; surah++) {
      final expected = _surahAyahCounts[surah - 1];
      if (counts[surah] != expected) {
        throw FormatException('Unexpected ayah count for surah $surah.');
      }
      for (var ayah = 1; ayah <= expected; ayah++) {
        final r = records[index++];
        if (r.surah != surah || r.ayah != ayah) {
          throw FormatException('Unexpected order or missing verse $surah:$ayah.');
        }
      }
    }
    return KfgqpcHafsV2Audit(
      records: List.unmodifiable(records),
      surahCounts: Map.unmodifiable(counts),
      pageCount: pages.length,
    );
  }

  /// RFC-4180 decoder (quotes, escaped quotes, newlines in fields, BOM).
  /// No Unicode normalization is performed.
  List<List<String>> _decodeCsv(String source) {
    final text = source.startsWith('\uFEFF') ? source.substring(1) : source;
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var quoted = false;
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (quoted) {
        if (char == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            quoted = false;
          }
        } else {
          field.write(char);
        }
      } else if (char == '"' && field.isEmpty) {
        quoted = true;
      } else if (char == ',') {
        row.add(field.toString());
        field.clear();
      } else if (char == '\n' || char == '\r') {
        if (char == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        row.add(field.toString());
        field.clear();
        if (row.any((v) => v.isNotEmpty)) rows.add(row);
        row = <String>[];
      } else {
        field.write(char);
      }
    }
    if (quoted) throw const FormatException('Unclosed quoted CSV field.');
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      if (row.any((v) => v.isNotEmpty)) rows.add(row);
    }
    return rows;
  }
}
