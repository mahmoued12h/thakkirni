// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../../core/config/build_flavour.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../search/domain/arabic_search_normalizer.dart';
import '../domain/mood_adhkar_picker.dart';
import '../domain/mood_content_plan.dart';
import '../domain/mood_hadiths.dart';

/// One sourced item shown in the companion. No wording is written here: the
/// text comes from the app's own Quran database or from a book bundled in the
/// library, and stays "pending review" like the rest of that content.
class MoodContentItem {
  const MoodContentItem({
    required this.kind,
    required this.text,
    required this.source,
  });
  final String kind;
  final String text;
  final String source;
}

List<dynamic>? _adhkarSectionsCache;

Future<List<dynamic>> _adhkarSections() async {
  // The reduced build ships without الأذكار النووية, so the companion suggests
  // Quran verses and hadiths only there.
  if (kFdroidFlavour) return const [];
  final cached = _adhkarSectionsCache;
  if (cached != null) return cached;
  final raw = await rootBundle.loadString('assets/library/adhkar_nawawi.json');
  final sections =
      (jsonDecode(raw) as Map<String, dynamic>)['sections'] as List<dynamic>;
  _adhkarSectionsCache = sections;
  return sections;
}

/// Loads what the companion suggests for a mood: verses from the Quran
/// database, remembrances from الأذكار النووية, and at most one hadith from the
/// app's hadith catalog when it matches the mood and carries an authentic
/// grade. Nothing is invented and nothing is fetched from outside the device.
Future<List<MoodContentItem>> loadMoodContent(
  WidgetRef ref,
  String mood, {
  required bool arabic,
  int verses = 2,
  int adhkar = 3,
}) async {
  final plan = moodContentPlans[mood];
  if (plan == null) return const [];

  final items = <MoodContentItem>[];
  final seen = <String>{};

  void add(String kind, String text, String source) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    if (!seen.add(normalizeSearchText(trimmed))) return;
    items.add(MoodContentItem(kind: kind, text: trimmed, source: source));
  }

  try {
    final db = ref.read(appDatabaseProvider);
    final rows = await (db.select(
      db.quranAyahs,
    )..where((a) => a.verseKey.isIn(plan.verseKeys))).get();
    final order = {
      for (var i = 0; i < plan.verseKeys.length; i++) plan.verseKeys[i]: i,
    };
    rows.sort(
      (a, b) => (order[a.verseKey] ?? 0).compareTo(order[b.verseKey] ?? 0),
    );
    for (final row in rows.take(verses)) {
      add(
        arabic ? 'آية' : 'Verse',
        row.textUthmani,
        arabic ? 'القرآن الكريم · ${row.verseKey}' : 'Quran · ${row.verseKey}',
      );
    }
  } catch (_) {
    // Leave the verses out rather than show a wrong reference.
  }

  final hadiths = moodHadiths[mood] ?? const <MoodHadith>[];
  final hadithItems = <MoodContentItem>[];
  for (final hadith in hadiths) {
    final text = hadith.text.trim();
    if (text.isEmpty) continue;
    hadithItems.add(
      MoodContentItem(
        kind: arabic ? 'حديث' : 'Hadith',
        text: text,
        source: hadith.takhrij(arabic: arabic),
      ),
    );
  }

  try {
    final picks = pickMoodAdhkar(
      await _adhkarSections(),
      plan.adhkarChapters,
      limit: adhkar,
    );
    final book = arabic ? 'الأذكار النووية' : 'Al-Adhkar (al-Nawawi)';
    for (final pick in picks) {
      // When the hadith for this state already carries the same words, the
      // remembrance is left out instead of repeating it.
      if (hadiths.any((hadith) => isCoveredByHadith(pick.text, hadith.text))) {
        continue;
      }
      add(
        arabic ? 'ذكر ودعاء' : 'Remembrance',
        pick.text,
        pick.source.isEmpty ? book : '$book · ${pick.source}',
      );
    }
  } catch (_) {
    // The book failed to load; the rest of the card still shows.
  }

  for (final item in hadithItems) {
    add(item.kind, item.text, item.source);
  }

  try {
    final db = ref.read(appDatabaseProvider);
    final keys = plan.keywords.map(normalizeSearchText).toList();
    bool hit(String text) {
      final normalized = normalizeSearchText(text);
      return keys.any(normalized.contains);
    }

    final rows =
        await (db.select(db.hadithCatalog)..where(
              (r) => r.verificationStatus.isIn(['approved', 'review_pending']),
            ))
            .get();
    for (final row in rows) {
      if (!isAuthenticGrade(row.grade)) continue;
      if (!hit(row.arabicText)) continue;
      add(
        arabic ? 'حديث' : 'Hadith',
        row.arabicText,
        '${row.collectionReference} · ${row.grade}',
      );
      break;
    }
  } catch (_) {
    // A missing or ungraded hadith is skipped, never guessed.
  }

  return items;
}
