// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// Approximate word timing for one ayah.
///
/// The reciter files are one recording per ayah and carry no word-level
/// timings, so the highlight is estimated: the ayah's duration is distributed
/// across its words by weight, and a word's weight is its letter count plus
/// one. Long words get proportionally more time than short ones, which keeps
/// the highlight close to the reciter without pretending to be exact.
library;

/// Diacritics, Quranic annotation marks and the tatweel do not take time to
/// recite, so they are left out of a word's weight.
final RegExp _kSilentMarks = RegExp(
  r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]',
);

double _weight(String word) {
  final letters = word.replaceAll(_kSilentMarks, '');
  return letters.length + 1;
}

/// Cumulative fractions at which each word ends, in reading order.
/// The last value is always 1.0.
List<double> wordBoundaries(List<String> words) {
  if (words.isEmpty) return const [1.0];
  final weights = [for (final w in words) _weight(w)];
  final total = weights.fold<double>(0, (a, b) => a + b);
  final out = <double>[];
  var acc = 0.0;
  for (final w in weights) {
    acc += w;
    out.add(total <= 0 ? 1.0 : acc / total);
  }
  out[out.length - 1] = 1.0;
  return out;
}

/// The word being recited at [progress] (0..1) of the ayah.
int wordIndexAt(List<double> boundaries, double progress) {
  if (boundaries.isEmpty) return 0;
  final p = progress.clamp(0.0, 1.0);
  for (var i = 0; i < boundaries.length; i++) {
    if (p <= boundaries[i]) return i;
  }
  return boundaries.length - 1;
}
