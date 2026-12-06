// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:flutter/services.dart';

/// Tajweed colouring for the Quran text the app already ships.
///
/// The annotations come from cpfair/quran-tajweed (CC BY 4.0), regenerated over
/// this app's own Tanzil Uthmani v1.1 text so the character offsets line up.
/// They are character ranges over the text; no letter was added or changed.
/// See assets/data/TAJWEED_NOTICE.txt.
///
/// The colours show where a rule applies. They are a reading aid, not a ruling
/// on anyone's recitation.

/// One colour family in the legend. Several rule names share a family so the
/// legend stays short enough to read on a phone.
class TajweedGroup {
  const TajweedGroup(this.key, this.labelAr, this.color);

  final String key;
  final String labelAr;
  final Color color;
}

const List<TajweedGroup> kTajweedGroups = [
  TajweedGroup('madd', 'مدّ', Color(0xFFFF8A80)),
  TajweedGroup('ghunnah', 'غنّة', Color(0xFF7BD88F)),
  TajweedGroup('ikhfa', 'إخفاء', Color(0xFFF0A93B)),
  TajweedGroup('idghaam', 'إدغام', Color(0xFFC39BF0)),
  TajweedGroup('iqlab', 'إقلاب', Color(0xFF4FD1C5)),
  TajweedGroup('qalqalah', 'قلقلة', Color(0xFF6FB3FF)),
  TajweedGroup('silent', 'لا يُنطق', Color(0xFF9AA0A6)),
];

/// Rule name as published by cpfair/quran-tajweed to the colour family.
const Map<String, String> _kRuleToGroup = {
  'madd_2': 'madd',
  'madd_246': 'madd',
  'madd_6': 'madd',
  'madd_muttasil': 'madd',
  'madd_munfasil': 'madd',
  'ghunnah': 'ghunnah',
  'ikhfa': 'ikhfa',
  'ikhfa_shafawi': 'ikhfa',
  'idghaam_ghunnah': 'idghaam',
  'idghaam_no_ghunnah': 'idghaam',
  'idghaam_mutajanisayn': 'idghaam',
  'idghaam_mutaqaribayn': 'idghaam',
  'idghaam_shafawi': 'idghaam',
  'iqlab': 'iqlab',
  'qalqalah': 'qalqalah',
  'hamzat_wasl': 'silent',
  'lam_shamsiyyah': 'silent',
  'silent': 'silent',
};

/// The legend family a published rule name belongs to, or null when the
/// app does not know that rule.
String? tajweedGroupKeyForRule(String rule) => _kRuleToGroup[rule];

TajweedGroup? tajweedGroup(String key) {
  for (final g in kTajweedGroups) {
    if (g.key == key) return g;
  }
  return null;
}

class TajweedRun {
  const TajweedRun(this.start, this.end, this.group);

  /// Inclusive start, exclusive end, in Unicode code points of the ayah text.
  final int start;
  final int end;
  final String group;

  TajweedGroup? get style => tajweedGroup(group);
}

/// The annotations for every ayah, loaded once from the bundled asset.
class TajweedIndex {
  TajweedIndex._(this._ayahs);

  final Map<String, List<TajweedRun>> _ayahs;

  static TajweedIndex? _instance;
  static Future<TajweedIndex>? _loading;

  static Future<TajweedIndex> load() {
    final ready = _instance;
    if (ready != null) return Future.value(ready);
    return _loading ??= _load();
  }

  static Future<TajweedIndex> _load() async {
    final raw = await rootBundle.loadString('assets/data/tajweed_annotations.json');
    final decoded = jsonDecode(raw);
    final ayahs = <String, List<TajweedRun>>{};
    if (decoded is Map<String, dynamic>) {
      final rules = [
        for (final r in (decoded['rules'] as List? ?? const [])) '$r',
      ];
      final entries = decoded['ayahs'];
      if (entries is Map<String, dynamic>) {
        entries.forEach((key, value) {
          if (value is! List) return;
          final runs = <TajweedRun>[];
          for (final item in value) {
            if (item is! List || item.length < 3) continue;
            final start = item[0];
            final end = item[1];
            final idx = item[2];
            if (start is! int || end is! int || idx is! int) continue;
            if (idx < 0 || idx >= rules.length) continue;
            final group = _kRuleToGroup[rules[idx]];
            if (group == null) continue;
            runs.add(TajweedRun(start, end, group));
          }
          if (runs.isNotEmpty) ayahs[key] = runs;
        });
      }
    }
    final index = TajweedIndex._(ayahs);
    _instance = index;
    return index;
  }

  bool get isEmpty => _ayahs.isEmpty;

  List<TajweedRun> runsFor(int surah, int ayah) =>
      _ayahs['$surah:$ayah'] ?? const [];
}
