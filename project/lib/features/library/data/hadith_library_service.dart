// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'hadith_text_fixes.dart';

/// A pinned, checksummed edition of a hadith collection.
/// Source: https://github.com/fawazahmed0/hadith-api (repository licence: Unlicense).
/// The URLs are pinned to one commit (df57907be35291c91ad6a6691180e22ca9920784) instead of the moving `1` ref, so a
/// book can never change under the app; the SHA-256 of every file is checked
/// against the same pinned list.
/// Text provenance of the dataset is NOT independently verified and nothing
/// here is scholarly reviewed. No grades are shown because the source has none.
class HadithEdition {
  const HadithEdition({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.url,
    required this.sha256Hex,
    required this.sizeBytes,
  });
  final String id;
  final String nameAr;
  final String nameEn;
  final String url;
  final String sha256Hex;
  final int sizeBytes;
  String get fileName => '$id.json';
}

const kHadithEditions = <HadithEdition>[
  HadithEdition(
    id: 'ara-bukhari',
    nameAr: 'صحيح البخاري',
    nameEn: 'Sahih al-Bukhari',
    url: 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions/ara-bukhari.min.json',
    sha256Hex:
        'f887d8724f75fb6e1d5d29342a173af5346ad9b933173c85e6e3cb570063ea33',
    sizeBytes: 9409647,
  ),
  HadithEdition(
    id: 'ara-muslim',
    nameAr: 'صحيح مسلم',
    nameEn: 'Sahih Muslim',
    url: 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions/ara-muslim.min.json',
    sha256Hex:
        '2cb296f3455ff8a3da9f6a0ca3de75da675788b2fb446ad316df297838e48217',
    sizeBytes: 8329204,
  ),
  HadithEdition(
    id: 'ara-abudawud',
    nameAr: 'سنن أبي داود',
    nameEn: 'Sunan Abi Dawud',
    url: 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions/ara-abudawud.min.json',
    sha256Hex:
        '30dd3792ea65abe7fd0be8d568809d4eac04e38cbbd588b9c6055218fe43675f',
    sizeBytes: 6623115,
  ),
  HadithEdition(
    id: 'ara-tirmidhi',
    nameAr: 'جامع الترمذي',
    nameEn: 'Jami at-Tirmidhi',
    url: 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions/ara-tirmidhi.min.json',
    sha256Hex:
        '22b7ffbbca9beb5d4f108cc0389a3cd16917876b3ceb32993c46e1554afd871b',
    sizeBytes: 6583667,
  ),
  HadithEdition(
    id: 'ara-nasai',
    nameAr: 'سنن النسائي',
    nameEn: 'Sunan an-Nasa\'i',
    url: 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions/ara-nasai.min.json',
    sha256Hex:
        '18294d8da9ec9a735719f26709858ac30657c1122f6a39d179f128bfc59ecb80',
    sizeBytes: 6447219,
  ),
  HadithEdition(
    id: 'ara-ibnmajah',
    nameAr: 'سنن ابن ماجه',
    nameEn: 'Sunan Ibn Majah',
    url: 'https://raw.githubusercontent.com/fawazahmed0/hadith-api/df57907be35291c91ad6a6691180e22ca9920784/editions/ara-ibnmajah.min.json',
    sha256Hex:
        '495fcccdea5f2d157794d2b1bd1eaa0e0a5ff5aeb6be2d7817de8f25e3b3349c',
    sizeBytes: 4971752,
  ),
];

class HadithEntry {
  const HadithEntry(this.number, this.book, this.text, this.normalized);
  final int number;
  final int book;
  final String text;
  final String normalized;
}

class LoadedEdition {
  const LoadedEdition(
    this.entries,
    this.sections, {
    this.skippedCorrupt = 0,
    this.repairedCorrupt = 0,
  });
  final List<HadithEntry> entries;
  final Map<int, String> sections;

  /// Records left out because the source text contains corrupted characters
  /// and no cross-checked repair exists.
  final int skippedCorrupt;

  /// Records whose corrupted characters were repaired from a second copy.
  final int repairedCorrupt;
}

/// Removes tashkeel and unifies alef/yaa/taa-marbuta forms for searching only.
String normalizeArabic(String input) {
  final b = StringBuffer();
  for (final r in input.runes) {
    if ((r >= 0x064B && r <= 0x065F) || r == 0x0670 || r == 0x0640) continue;
    if (r == 0x0622 || r == 0x0623 || r == 0x0625 || r == 0x0671) {
      b.writeCharCode(0x0627);
    } else if (r == 0x0624) {
      b.writeCharCode(0x0648);
    } else if (r == 0x0626) {
      b.writeCharCode(0x064A);
    } else if (r == 0x0621) {
      continue;
    } else if (r == 0x0649) {
      b.writeCharCode(0x064A);
    } else if (r == 0x0629) {
      b.writeCharCode(0x0647);
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString().toLowerCase();
}

/// Parses the edition JSON. Empty-text records are skipped (the source has
/// some placeholders). Text is kept verbatim, except that a record whose text
/// carries U+FFFD replacement characters is repaired from [fixes] when a
/// cross-checked replacement exists for its number; otherwise it is skipped.
LoadedEdition parseEditionJson(
  String raw, {
  String editionId = '',
  Map<String, Map<int, String>> fixes = kHadithTextFixes,
}) {
  final data = jsonDecode(raw) as Map<String, dynamic>;
  final meta = (data['metadata'] as Map<String, dynamic>?) ?? const {};
  final secRaw = (meta['sections'] as Map<String, dynamic>?) ?? const {};
  final sections = <int, String>{};
  secRaw.forEach((k, v) {
    final i = int.tryParse(k);
    if (i != null) sections[i] = (v as String).trim();
  });
  final editionFixes = fixes[editionId] ?? const <int, String>{};
  final out = <HadithEntry>[];
  var skipped = 0;
  var repaired = 0;
  for (final item in (data['hadiths'] as List<dynamic>)) {
    final m = item as Map<String, dynamic>;
    var text = (m['text'] as String? ?? '').trim();
    if (text.isEmpty) continue;
    if (text.contains('\u{FFFD}')) {
      final number = (m['hadithnumber'] as num?)?.toInt() ?? 0;
      final fix = editionFixes[number];
      if (fix == null) {
        skipped++;
        continue;
      }
      text = text.replaceFirst(RegExp('\u{FFFD}+'), fix);
      if (text.contains('\u{FFFD}')) {
        skipped++;
        continue;
      }
      repaired++;
    }
    final ref = m['reference'] as Map<String, dynamic>?;
    final book = (ref?['book'] as num?)?.toInt() ?? 0;
    final number = (m['hadithnumber'] as num?)?.toInt() ?? 0;
    out.add(HadithEntry(number, book, text, normalizeArabic(text)));
  }
  return LoadedEdition(out, sections,
      skippedCorrupt: skipped, repairedCorrupt: repaired);
}

Future<LoadedEdition> _loadInIsolate(List<String> args) async {
  final raw = await File(args[0]).readAsString();
  return parseEditionJson(raw, editionId: args[1]);
}

class HadithLibraryService {
  HadithLibraryService({Dio? dio}) : _dio = dio ?? Dio();
  final Dio _dio;

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory(p.join(base.path, 'hadith_library'));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<File> fileFor(HadithEdition e) async =>
      File(p.join((await _dir()).path, e.fileName));

  Future<bool> isDownloaded(HadithEdition e) async =>
      (await fileFor(e)).exists();

  Future<String> _sha256Of(File f) async {
    final digest = await sha256.bind(f.openRead()).first;
    return digest.toString();
  }

  /// Downloads to a temporary file, verifies SHA-256 against the pinned value,
  /// and only then moves it into place. A mismatch deletes the file.
  Future<void> download(
    HadithEdition e, {
    void Function(double)? onProgress,
  }) async {
    final dest = await fileFor(e);
    final tmp = File('${dest.path}.part');
    if (await tmp.exists()) await tmp.delete();
    await _dio.download(
      e.url,
      tmp.path,
      onReceiveProgress: (r, t) {
        final total = t > 0 ? t : e.sizeBytes;
        onProgress?.call((r / total).clamp(0.0, 1.0));
      },
    );
    final got = await _sha256Of(tmp);
    if (got != e.sha256Hex) {
      await tmp.delete();
      throw const FormatException('checksum-mismatch');
    }
    if (await dest.exists()) await dest.delete();
    await tmp.rename(dest.path);
  }

  Future<void> remove(HadithEdition e) async {
    final f = await fileFor(e);
    if (await f.exists()) await f.delete();
  }

  /// Re-verifies the stored file, then parses it off the UI thread.
  Future<LoadedEdition> load(HadithEdition e) async {
    final f = await fileFor(e);
    if (!await f.exists()) throw const FileSystemException('not-downloaded');
    final got = await _sha256Of(f);
    if (got != e.sha256Hex) {
      await f.delete();
      throw const FormatException('checksum-mismatch');
    }
    return compute(_loadInIsolate, <String>[f.path, e.id]);
  }
}
