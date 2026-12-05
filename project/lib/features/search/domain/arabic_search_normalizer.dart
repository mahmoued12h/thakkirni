// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
/// Normalizes Arabic text for tolerant offline search.
/// Keeps the original display text untouched; use only for matching.
String normalizeSearchText(String input) {
  return input
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
      .replaceAll('\u0640', '')
      .replaceAll(RegExp(r'[إأآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
}

/// One-letter Arabic prefixes that users often type as a separate word,
/// for example "و الذين" for "والذين".
const _detachedPrefixes = {'و', 'ف', 'ب', 'ل', 'ك', 'س'};

/// Splits a user query into search tokens after normalization.
/// A lone detached prefix letter (such as the "و" in "و الذين") is dropped,
/// because the stored text has it attached to the next word. If the query is
/// only prefix letters, they are kept so the search still does something.
List<String> searchTokens(String query) {
  final normalized = normalizeSearchText(query);
  if (normalized.isEmpty) return const [];
  final all = normalized.split(' ').where((t) => t.isNotEmpty).toList();
  final kept = all.where((t) => !_detachedPrefixes.contains(t)).toList();
  return kept.isEmpty ? all : kept;
}

/// True when every token occurs in the already-normalized text.
/// Matching is order-independent and works across diacritics and spacing.
bool searchTextMatches(String normalizedText, List<String> tokens) {
  if (tokens.isEmpty) return false;
  for (final token in tokens) {
    if (!normalizedText.contains(token)) return false;
  }
  return true;
}
