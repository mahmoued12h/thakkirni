import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'kfgqpc_hafs_v2_csv_parser.dart';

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
}
