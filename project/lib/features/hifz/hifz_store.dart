// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:shared_preferences/shared_preferences.dart';

import 'hifz_logic.dart';

const _kMemorisedKey = 'hifz_memorised_v1';

/// On-device only. Lives in shared preferences, so the existing backup and
/// restore carries it. Marks are set by the user, the app does not judge.
class HifzStore {
  Future<Map<String, MemorisedAyah>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return decodeMemorised(prefs.getString(_kMemorisedKey));
  }

  Future<void> _save(Map<String, MemorisedAyah> m) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kMemorisedKey, encodeMemorised(m));
  }

  Future<void> markRange(int surah, int from, int to) async {
    final m = await load();
    final due = epochDay(DateTime.now()) + kReviewGapsDays.first;
    for (var a = from; a <= to; a++) {
      m.putIfAbsent('$surah:$a', () => MemorisedAyah(surah, a, 0, due));
    }
    await _save(m);
  }

  Future<void> reviewRange(int surah, int from, int to) async {
    final m = await load();
    final today = epochDay(DateTime.now());
    for (var a = from; a <= to; a++) {
      final cur = m['$surah:$a'];
      if (cur != null) m['$surah:$a'] = cur.reviewed(today);
    }
    await _save(m);
  }

  Future<void> unmarkRange(int surah, int from, int to) async {
    final m = await load();
    for (var a = from; a <= to; a++) {
      m.remove('$surah:$a');
    }
    await _save(m);
  }
}
