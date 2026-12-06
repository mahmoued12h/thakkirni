// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// Measured word-by-word timings for one reciter, from the quran-align
/// project (https://github.com/cpfair/quran-align, data CC BY 4.0).
///
/// The bundled file holds, for every ayah, a flat list of start/end
/// milliseconds per word: `[start0, end0, start1, end1, ...]`. Where the
/// aligner could not separate two words, both carry the span of the segment
/// they share. An ayah missing from the file falls back to the estimate in
/// `word_timing.dart`.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

class WordTimings {
  WordTimings._(this.reciterId, this._ayahs);

  /// Matches [Reciter.id]; timings only apply to that reciter's audio.
  final String reciterId;
  final Map<String, List<int>> _ayahs;

  /// Only Sudais is bundled: he is the reciter most sessions use, and each
  /// reciter's timing file is about 0.9 MB.
  static const String sudaisAsset = 'assets/data/word_timings/sudais.json';

  static Future<WordTimings?> load({String asset = sudaisAsset}) async {
    try {
      final raw = await rootBundle.loadString(asset);
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final ayahs = <String, List<int>>{};
      (map['ayahs'] as Map<String, dynamic>).forEach((key, value) {
        ayahs[key] = [for (final n in (value as List)) (n as num).toInt()];
      });
      return WordTimings._(map['id'] as String? ?? '', ayahs);
    } catch (_) {
      return null;
    }
  }

  /// `[start, end]` in ms for every word of the ayah, in reading order, or
  /// null when this reciter's file has no entry for it.
  List<int>? spansFor(int surah, int ayah) => _ayahs['$surah:$ayah'];
}

/// The word being recited at [positionMs] within the ayah, given a flat
/// `[start, end, ...]` list. Positions before the first word and after the
/// last one stay on the nearest word.
int wordIndexAtMs(List<int> spans, int positionMs) {
  final words = spans.length ~/ 2;
  if (words == 0) return 0;
  if (positionMs <= spans[0]) return 0;
  for (var i = 0; i < words; i++) {
    if (positionMs < spans[i * 2 + 1]) return i;
  }
  return words - 1;
}
