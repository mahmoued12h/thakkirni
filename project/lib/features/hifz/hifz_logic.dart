// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

/// How much of an ayah is hidden during a memorisation session.
enum HideMode { none, words, ayah }

/// Hides every third word (starting from the second), so the user must recall
/// the missing ones. Pure function, stable for the same text.
List<bool> hiddenWordMask(String text, HideMode mode) {
  final words = text.trim().split(RegExp(r'\s+'));
  return [
    for (var i = 0; i < words.length; i++)
      switch (mode) {
        HideMode.none => false,
        HideMode.words => i % 3 == 1,
        HideMode.ayah => true,
      },
  ];
}

/// Review gaps in days after each successful review (spaced repetition,
/// deliberately simple). The app only schedules; it never judges recitation.
const List<int> kReviewGapsDays = [1, 3, 7, 14, 30, 60];

int epochDay(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

class MemorisedAyah {
  const MemorisedAyah(this.surah, this.ayah, this.stage, this.dueDay);
  final int surah;
  final int ayah;
  final int stage;
  final int dueDay;

  MemorisedAyah reviewed(int today) {
    final next = stage + 1;
    final gap = kReviewGapsDays[next.clamp(0, kReviewGapsDays.length - 1)];
    return MemorisedAyah(surah, ayah, next, today + gap);
  }
}

/// A contiguous run of ayahs in one surah.
class AyahRun {
  const AyahRun(this.surah, this.from, this.to);
  final int surah;
  final int from;
  final int to;
}

/// Groups ayahs into contiguous runs, ordered by surah then ayah.
List<AyahRun> groupRuns(Iterable<MemorisedAyah> items) {
  final sorted = items.toList()
    ..sort((a, b) => a.surah != b.surah ? a.surah - b.surah : a.ayah - b.ayah);
  final runs = <AyahRun>[];
  for (final m in sorted) {
    if (runs.isNotEmpty &&
        runs.last.surah == m.surah &&
        runs.last.to == m.ayah - 1) {
      final l = runs.removeLast();
      runs.add(AyahRun(l.surah, l.from, m.ayah));
    } else {
      runs.add(AyahRun(m.surah, m.ayah, m.ayah));
    }
  }
  return runs;
}

String encodeMemorised(Map<String, MemorisedAyah> m) => jsonEncode({
      for (final e in m.entries)
        e.key: [e.value.stage, e.value.dueDay],
    });

Map<String, MemorisedAyah> decodeMemorised(String? raw) {
  if (raw == null || raw.isEmpty) return {};
  try {
    final d = jsonDecode(raw) as Map<String, dynamic>;
    final out = <String, MemorisedAyah>{};
    for (final e in d.entries) {
      final parts = e.key.split(':');
      final v = e.value as List<dynamic>;
      out[e.key] = MemorisedAyah(
        int.parse(parts[0]),
        int.parse(parts[1]),
        v[0] as int,
        v[1] as int,
      );
    }
    return out;
  } catch (_) {
    return {};
  }
}
