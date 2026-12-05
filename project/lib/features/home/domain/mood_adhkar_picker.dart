// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import '../../search/domain/arabic_search_normalizer.dart';

/// One remembrance picked from a book that is already in the app's library.
/// Nothing here writes religious text: every pick is copied from the bundled
/// book together with the book's own takhrij, and stays "pending review".
class MoodAdhkarPick {
  const MoodAdhkarPick({
    required this.chapter,
    required this.text,
    required this.source,
  });
  final String chapter;
  final String text;
  final String source;
}

/// How a supplication starts in the bundled adhkar books. Used only to keep
/// instructional prose ("pray two rak'ahs", "he looked at the sky and said")
/// out of a list the user is meant to recite.
const _dhikrOpenings = <String>[
  'اللهم',
  'لا اله',
  'سبحان',
  'الحمد',
  'رب',
  'استغفر',
  'حسبي',
  'قدر',
  'الله اكبر',
  'يا حي',
  'لا حول',
  'الله الله',
  'لبيك',
  'رضيت',
  'امنت',
  'بسم الله',
];

/// True when the item is text the user can recite as it stands.
bool isRecitableDhikr(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  // Quranic verses are shown from the app's own Quran text instead.
  if (trimmed.contains('﴿') || trimmed.contains('﴾')) return false;
  final normalized = normalizeSearchText(trimmed);
  if (normalized.length < 8 || normalized.length > 400) return false;
  return _dhikrOpenings.any(normalized.startsWith);
}

/// Keeps the first two references of a takhrij line so a card stays readable.
String shortSource(String source) {
  final parts = source
      .split('|')
      .map((part) => part.trim().replaceAll(RegExp(r'[:：]+$'), '').trim())
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '';
  final joined = parts.take(2).join(' · ');
  return joined.length <= 90 ? joined : '${joined.substring(0, 88)}…';
}

/// True when a remembrance is already carried by the wording of the hadith
/// shown for the same state, so the card does not repeat it. Very short
/// remembrances (two meaningful words or fewer) are never treated as covered.
bool isCoveredByHadith(String dhikr, String hadith, {double threshold = 0.6}) {
  final words = normalizeSearchText(dhikr)
      .split(' ')
      .where((word) => word.length > 2)
      .toSet();
  if (words.length < 3) return false;
  final hadithWords = normalizeSearchText(hadith).split(' ').toSet();
  final shared = words.where(hadithWords.contains).length / words.length;
  return shared >= threshold;
}

/// True when a hadith grade says the narration is authentic or good.
/// Anything weak, rejected or fabricated is refused.
bool isAuthenticGrade(String grade) {
  final g = normalizeSearchText(grade);
  if (g.isEmpty) return false;
  for (final bad in const ['ضعيف', 'منكر', 'موضوع', 'متروك', 'شاذ']) {
    if (g.contains(bad)) return false;
  }
  return g.contains('صحيح') || g.contains('حسن');
}

/// Picks up to [limit] recitable remembrances from the given chapter titles,
/// in chapter order, skipping repeats and long or instructional items.
List<MoodAdhkarPick> pickMoodAdhkar(
  List<dynamic> sections,
  List<String> chapterTitles, {
  int limit = 3,
}) {
  final picks = <MoodAdhkarPick>[];
  final seen = <String>{};
  for (final title in chapterTitles) {
    for (final section in sections) {
      if (section is! Map) continue;
      if ((section['t'] as String?) != title) continue;
      final items = section['items'];
      if (items is! List) continue;
      for (final item in items) {
        if (item is! Map) continue;
        final text = (item['ar'] as String?) ?? '';
        if (!isRecitableDhikr(text)) continue;
        if (!seen.add(normalizeSearchText(text))) continue;
        picks.add(
          MoodAdhkarPick(
            chapter: title,
            text: text.trim(),
            source: shortSource((item['src'] as String?) ?? ''),
          ),
        );
        if (picks.length >= limit) return picks;
      }
    }
  }
  return picks;
}
