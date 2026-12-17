// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// Comparing what the microphone heard with the ayah text.
///
/// This only compares letters: it strips diacritics and recitation marks,
/// unifies the alef and hamza forms, and aligns the heard words with the
/// written ones. It flags a word as missed or as different. It does not judge
/// tajweed, madd, or pronunciation quality, and it never invents a correction.
library;

enum TasmiStatus { matched, missed, wrong }

class TasmiWord {
  const TasmiWord(this.expected, this.status, [this.heard]);

  /// The word as written in the mushaf.
  final String expected;
  final TasmiStatus status;

  /// What the recogniser heard in place of this word, when it heard something
  /// different. Null for a missed word.
  final String? heard;
}

class TasmiResult {
  const TasmiResult({
    required this.words,
    required this.matched,
    required this.missed,
    required this.wrong,
    required this.extra,
  });

  final List<TasmiWord> words;
  final int matched;
  final int missed;
  final int wrong;

  /// Words the recogniser heard that have no place in the ayah (usually a
  /// repeated or restarted word). Counted, not shown per word.
  final int extra;

  int get total => words.length;

  /// Share of the ayah's words that were heard correctly, 0..1.
  double get accuracy => words.isEmpty ? 0 : matched / words.length;
}

/// Letters only: no diacritics, no recitation marks, no tatweel, unified
/// alef/ya/ta-marbuta, single spaces.
String normalizeArabic(String input) {
  var s = input;
  s = s.replaceAll(
    RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]'),
    '',
  );
  s = s.replaceAll(RegExp(r'[\u0622\u0623\u0625\u0671]'), '\u0627');
  s = s.replaceAll('\u0649', '\u064A');
  s = s.replaceAll('\u0629', '\u0647');
  s = s.replaceAll(RegExp(r'[^\u0621-\u064A\s]'), ' ');
  s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  return s;
}

/// Splits a transcript into words, dropping anything that normalises to empty.
List<String> tasmiWords(String transcript) => [
      for (final w in transcript.split(RegExp(r'\s+')))
        if (normalizeArabic(w).isNotEmpty) w,
    ];

enum _Op { match, substitute, delete, insert }

/// One letter apart counts as the same word: the recogniser drops or swaps a
/// letter far more often than a person mispronounces a whole word, and flagging
/// those as mistakes teaches the wrong thing.
bool _oneLetterApart(String a, String b) {
  if (a == b) return true;
  if (a.length < 3 || b.length < 3) return false;
  if ((a.length - b.length).abs() > 1) return false;
  var i = 0, j = 0, edits = 0;
  while (i < a.length && j < b.length) {
    if (a[i] == b[j]) {
      i++;
      j++;
      continue;
    }
    edits++;
    if (edits > 1) return false;
    if (a.length > b.length) {
      i++;
    } else if (b.length > a.length) {
      j++;
    } else {
      i++;
      j++;
    }
  }
  edits += (a.length - i) + (b.length - j);
  return edits <= 1;
}

/// Aligns the heard words with the expected ones (Levenshtein) and reports each
/// expected word as matched, missed or different.
TasmiResult alignTasmi(List<String> expectedWords, List<String> heardWords) {
  final e = [for (final w in expectedWords) normalizeArabic(w)];
  final h = [for (final w in heardWords) normalizeArabic(w)];
  final n = e.length;
  final m = h.length;

  final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  for (var i = 0; i <= n; i++) {
    dp[i][0] = i;
  }
  for (var j = 0; j <= m; j++) {
    dp[0][j] = j;
  }
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      final same = _oneLetterApart(e[i - 1], h[j - 1]);
      final sub = dp[i - 1][j - 1] + (same ? 0 : 1);
      final del = dp[i - 1][j] + 1;
      final ins = dp[i][j - 1] + 1;
      var best = sub;
      if (del < best) best = del;
      if (ins < best) best = ins;
      dp[i][j] = best;
    }
  }

  var i = n;
  var j = m;
  final ops = <_Op>[];
  final opI = <int>[];
  final opJ = <int>[];
  while (i > 0 || j > 0) {
    if (i > 0 && j > 0 && _oneLetterApart(e[i - 1], h[j - 1]) && dp[i][j] == dp[i - 1][j - 1]) {
      ops.add(_Op.match);
      opI.add(i - 1);
      opJ.add(j - 1);
      i--;
      j--;
    } else if (i > 0 && j > 0 && dp[i][j] == dp[i - 1][j - 1] + 1) {
      ops.add(_Op.substitute);
      opI.add(i - 1);
      opJ.add(j - 1);
      i--;
      j--;
    } else if (i > 0 && dp[i][j] == dp[i - 1][j] + 1) {
      ops.add(_Op.delete);
      opI.add(i - 1);
      opJ.add(-1);
      i--;
    } else {
      ops.add(_Op.insert);
      opI.add(-1);
      opJ.add(j - 1);
      j--;
    }
  }

  final words = <TasmiWord>[];
  var matched = 0;
  var missed = 0;
  var wrong = 0;
  var extra = 0;
  for (var k = ops.length - 1; k >= 0; k--) {
    switch (ops[k]) {
      case _Op.match:
        words.add(TasmiWord(expectedWords[opI[k]], TasmiStatus.matched,
            heardWords[opJ[k]]));
        matched++;
      case _Op.substitute:
        words.add(TasmiWord(expectedWords[opI[k]], TasmiStatus.wrong,
            heardWords[opJ[k]]));
        wrong++;
      case _Op.delete:
        words.add(TasmiWord(expectedWords[opI[k]], TasmiStatus.missed));
        missed++;
      case _Op.insert:
        extra++;
    }
  }

  return TasmiResult(
    words: words,
    matched: matched,
    missed: missed,
    wrong: wrong,
    extra: extra,
  );
}
