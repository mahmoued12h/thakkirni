// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
/// Chooses where the printed lines of a Mushaf page break.
///
/// The KFGQPC dataset records the first and last printed line of every ayah,
/// but not the break positions inside it. This picks the breaks that make all
/// lines as even as possible, using the real measured word widths, while
/// keeping every word inside the line range of its ayah. Pure Dart, no data.
class BalancedLines {
  const BalancedLines(this.ends, this.relaxed);

  /// ends[k] is the exclusive end index (in the flat word list) of text line k.
  final List<int> ends;

  /// Indices k of text lines that end a block before an ornament line
  /// (surah end), which print short and centred instead of justified.
  final Set<int> relaxed;
}

/// [widths], [lo] and [hi] describe the flat reading-order list of units
/// (words and ayah-end markers): measured width, first and last allowed line.
/// [textLines] are the printed line numbers that carry text, ascending.
/// Returns null when no assignment fits the ranges.
BalancedLines? balanceLines({
  required List<double> widths,
  required List<int> lo,
  required List<int> hi,
  required List<int> textLines,
}) {
  final n = widths.length;
  final lines = textLines.length;
  if (n == 0 || lines == 0 || n < lines) return null;
  final prefix = List<double>.filled(n + 1, 0);
  for (var i = 0; i < n; i++) {
    prefix[i + 1] = prefix[i] + widths[i];
  }
  final target = prefix[n] / lines;
  const inf = 1e30;
  final cost = List.generate(lines + 1, (_) => List<double>.filled(n + 1, inf));
  final back = List.generate(lines + 1, (_) => List<int>.filled(n + 1, -1));
  cost[0][0] = 0;
  final relaxed = <int>{};
  for (var k = 0; k < lines; k++) {
    final line = textLines[k];
    final short = k < lines - 1 && !textLines.contains(line + 1);
    if (short) relaxed.add(k);
    for (var i = 1; i <= n; i++) {
      // Units j..i-1 go on this line; walk j downwards while they stay legal.
      for (var j = i - 1; j >= 0; j--) {
        if (lo[j] > line || hi[j] < line) break;
        final before = cost[k][j];
        if (before >= inf) continue;
        final w = prefix[i] - prefix[j];
        final d = short ? (w > target ? w - target : 0.0) : w - target;
        final c = before + d * d;
        if (c < cost[k + 1][i]) {
          cost[k + 1][i] = c;
          back[k + 1][i] = j;
        }
      }
    }
  }
  if (cost[lines][n] >= inf) return null;
  final ends = List<int>.filled(lines, 0);
  var i = n;
  for (var k = lines; k >= 1; k--) {
    ends[k - 1] = i;
    i = back[k][i];
  }
  return BalancedLines(ends, relaxed);
}
