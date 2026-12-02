// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/app_database.dart';

/// Verse keys only. The Arabic text always comes from the app's Quran table.
const widgetVerseKeys = <String>[
  '2:255', '94:5', '94:6', '13:28', '2:286', '65:3', '39:53', '14:7', '3:139', '2:153', '3:135', '9:40',
];

const widgetItemsKey = 'widget_items_v1';
const widgetShowAyahKey = 'widget_show_ayah';
const widgetShowHadithKey = 'widget_show_hadith';
const widgetShowSunnahKey = 'widget_show_sunnah';
const widgetSlotMinutesKey = 'widget_slot_minutes';
const widgetTextSpKey = 'widget_text_sp';
const _maxChars = 260;

/// Collects short items from the app's own database and stores them where the
/// native Android widget reads them. Nothing here is typed or invented; every
/// item stays "pending review". Returns the number of items stored.
Future<int> syncHomeWidgetContent(AppDatabase db, {DateTime? now}) async {
  final items = <Map<String, String>>[];
  final prefsForKinds = await SharedPreferences.getInstance();
  final showAyah = prefsForKinds.getBool(widgetShowAyahKey) ?? true;
  final showHadith = prefsForKinds.getBool(widgetShowHadithKey) ?? true;
  final showSunnah = prefsForKinds.getBool(widgetShowSunnahKey) ?? true;
  try {
    final ayat = await (db.select(db.quranAyahs)..where((a) => a.verseKey.isIn(widgetVerseKeys))).get();
    for (final a in ayat) {
      if (showAyah && a.textUthmani.length <= _maxChars) {
        items.add({'kind': 'آية · قيد المراجعة', 'text': a.textUthmani, 'source': 'القرآن الكريم · ${a.verseKey}'});
      }
    }
    final hadith = await (db.select(db.hadithCatalog)
          ..where((r) => r.verificationStatus.isIn(['approved', 'review_pending'])))
        .get();
    for (final r in hadith) {
      if (r.sourceId == 'sahih_muslim_fawaz_api_v1') continue;
      if (r.arabicText.length > _maxChars || r.arabicText.trim().isEmpty) continue;
      final isSunnah = r.topic.startsWith('سنة نبوية:') || r.topic.startsWith('أدب نبوي:');
      if (isSunnah ? !showSunnah : !showHadith) continue;
      items.add({
        'kind': isSunnah ? 'سنة نبوية · قيد المراجعة' : 'حديث · قيد المراجعة',
        'text': r.arabicText,
        'source': r.collectionReference,
      });
    }
  } catch (_) {
    return 0;
  }
  if (items.isEmpty) {
    // Nothing selected (or nothing available): clear the stored list so the
    // widget shows its placeholder instead of stale items.
    await prefsForKinds.remove(widgetItemsKey);
    return 0;
  }
  // Deterministic daily shuffle so the order changes each day.
  final d = now ?? DateTime.now();
  final seed = d.year * 10000 + d.month * 100 + d.day;
  var state = seed;
  int next() {
    state = (state * 1103515245 + 12345) & 0x7fffffff;
    return state;
  }
  for (var i = items.length - 1; i > 0; i--) {
    final j = next() % (i + 1);
    final tmp = items[i];
    items[i] = items[j];
    items[j] = tmp;
  }
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(widgetItemsKey, jsonEncode(items.take(40).toList()));
  return items.length > 40 ? 40 : items.length;
}
