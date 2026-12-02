// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:collection';

/// Isolated parser for the Hafs 20 CSV. It never writes to the app Quran DB.
/// Text is preserved exactly; only CSV quoting is decoded.
class Hafs20AyahRecord {
  const Hafs20AyahRecord({
    required this.id,
    required this.surah,
    required this.ayah,
    required this.uthmani,
  });

  final int id;
  final int surah;
  final int ayah;
  final String uthmani;

  String get verseKey => '$surah:$ayah';
}

class Hafs20CsvAudit {
  const Hafs20CsvAudit({
    required this.records,
    required this.surahCounts,
    required this.uniqueCodePoints,
  });

  final List<Hafs20AyahRecord> records;
  final Map<int, int> surahCounts;
  final int uniqueCodePoints;
}

class Hafs20AyahCsvParser {
  const Hafs20AyahCsvParser();

  Hafs20CsvAudit parseAndValidate(String source) {
    final rows = _decodeCsv(source);
    if (rows.isEmpty) throw const FormatException('Hafs 20 CSV is empty.');
    final header = rows.first;
    const expected = ['id', 'sura', 'aya', 'uthmani'];
    if (header.length != expected.length ||
        List.generate(expected.length, (i) => header[i].trim().toLowerCase())
            .join('|') != expected.join('|')) {
      throw const FormatException('Unexpected Hafs 20 CSV header.');
    }

    final records = <Hafs20AyahRecord>[];
    final keys = <String>{};
    final counts = <int, int>{};
    final codePoints = HashSet<int>();
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.length != 4) {
        throw FormatException('Invalid column count on CSV row ${i + 1}.');
      }
      final id = int.tryParse(row[0]);
      final surah = int.tryParse(row[1]);
      final ayah = int.tryParse(row[2]);
      final text = row[3];
      if (id == null || surah == null || ayah == null ||
          surah < 1 || surah > 114 || ayah < 1 || text.trim().isEmpty) {
        throw FormatException('Invalid Quran record on CSV row ${i + 1}.');
      }
      if (id != records.length + 1) {
        throw FormatException('Non-sequential record ID at CSV row ${i + 1}.');
      }
      final key = '$surah:$ayah';
      if (!keys.add(key)) throw FormatException('Duplicate verse key: $key.');
      records.add(Hafs20AyahRecord(
        id: id, surah: surah, ayah: ayah, uthmani: text,
      ));
      counts.update(surah, (count) => count + 1, ifAbsent: () => 1);
      for (final rune in text.runes) {
        codePoints.add(rune);
      }
    }

    const expectedSurahCounts = [
      7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99,
      128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60,
      34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35,
      38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11,
      11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40,
      46, 42, 29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8,
      8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6
    ];
    if (records.length != 6236 || counts.length != 114) {
      throw FormatException(
        'Hafs 20 must contain 6236 ayahs across 114 surahs; '
        'found ${records.length} ayahs across ${counts.length} surahs.',
      );
    }
    var expectedId = 0;
    for (var surah = 1; surah <= 114; surah++) {
      final expectedAyah = expectedSurahCounts[surah - 1];
      if (counts[surah] != expectedAyah) {
        throw FormatException('Unexpected ayah count for surah $surah.');
      }
      for (var ayah = 1; ayah <= expectedAyah; ayah++) {
        expectedId++;
        final record = records[expectedId - 1];
        if (record.surah != surah || record.ayah != ayah ||
            !keys.contains('$surah:$ayah')) {
          throw FormatException(
            'Unexpected verse order or missing verse $surah:$ayah.',
          );
        }
      }
    }

    return Hafs20CsvAudit(
      records: List.unmodifiable(records),
      surahCounts: Map.unmodifiable(counts),
      uniqueCodePoints: codePoints.length,
    );
  }

  /// Small RFC-4180-compatible decoder, including escaped quotes and newlines
  /// inside quoted fields. No Unicode normalization is performed.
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
        if (char == '\r' && i + 1 < text.length && text[i + 1] == '\n') {
          i++;
        }
        row.add(field.toString());
        field.clear();
        if (row.any((value) => value.isNotEmpty)) rows.add(row);
        row = <String>[];
      } else {
        field.write(char);
      }
    }
    if (quoted) throw const FormatException('Unclosed quoted CSV field.');
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      if (row.any((value) => value.isNotEmpty)) rows.add(row);
    }
    return rows;
  }
}
