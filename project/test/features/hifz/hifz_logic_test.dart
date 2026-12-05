// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/hifz/hifz_logic.dart';

void main() {
  test('word mask hides every third word, stable', () {
    final m = hiddenWordMask('a b c d e f', HideMode.words);
    expect(m, [false, true, false, false, true, false]);
    expect(hiddenWordMask('a b', HideMode.none), [false, false]);
    expect(hiddenWordMask('a b', HideMode.ayah), [true, true]);
  });

  test('runs group contiguous ayahs per surah', () {
    final runs = groupRuns(const [
      MemorisedAyah(2, 3, 0, 1),
      MemorisedAyah(1, 2, 0, 1),
      MemorisedAyah(1, 1, 0, 1),
      MemorisedAyah(1, 4, 0, 1),
      MemorisedAyah(2, 4, 0, 1),
    ]);
    expect([for (final r in runs) '${r.surah}:${r.from}-${r.to}'],
        ['1:1-2', '1:4-4', '2:3-4']);
  });

  test('review moves stage and due date forward, clamped at last gap', () {
    var m = const MemorisedAyah(1, 1, 0, 10);
    m = m.reviewed(100);
    expect([m.stage, m.dueDay], [1, 103]);
    for (var i = 0; i < 10; i++) {
      m = m.reviewed(200);
    }
    expect(m.dueDay, 260);
  });

  test('encode/decode round trips and tolerates garbage', () {
    final src = {'1:2': const MemorisedAyah(1, 2, 3, 99)};
    final back = decodeMemorised(encodeMemorised(src));
    expect(back['1:2']!.stage, 3);
    expect(back['1:2']!.dueDay, 99);
    expect(decodeMemorised('not json'), isEmpty);
    expect(decodeMemorised(null), isEmpty);
  });
}
