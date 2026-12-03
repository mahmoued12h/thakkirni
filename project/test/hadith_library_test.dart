import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/library/data/hadith_library_service.dart';

void main() {
  test('normalizeArabic strips tashkeel and unifies alef', () {
    expect(normalizeArabic('إِنَّمَا الأَعْمَالُ'), normalizeArabic('انما الاعمال'));
  });

  test('normalizeArabic unifies hamza, taa marbuta and yaa variants', () {
    expect(normalizeArabic('مُؤْمِنَةٌ'), normalizeArabic('مومنه'));
    expect(normalizeArabic('الصَّلَاةِ'), normalizeArabic('الصلاه'));
    expect(normalizeArabic('رَئِيس'), normalizeArabic('رييس'));
  });

  test('parseEditionJson hides records with corrupted characters and counts them', () {
    final raw = jsonEncode({
      'metadata': {'sections': {'1': 'Faith'}},
      'hadiths': [
        {'hadithnumber': 1, 'text': 'نَصٌّ سليم', 'reference': {'book': 1, 'hadith': 1}},
        {'hadithnumber': 2, 'text': 'نص \u{FFFD}تالف', 'reference': {'book': 1, 'hadith': 2}},
      ],
    });
    final e = parseEditionJson(raw);
    expect(e.entries.length, 1);
    expect(e.skippedCorrupt, 1);
  });

  test('parseEditionJson keeps text verbatim and skips empty records', () {
    final raw = jsonEncode({
      'metadata': {'sections': {'0': '', '1': 'Faith'}},
      'hadiths': [
        {'hadithnumber': 1, 'text': 'نَصٌّ', 'reference': {'book': 1, 'hadith': 1}},
        {'hadithnumber': 2, 'text': '', 'reference': {'book': 1, 'hadith': 2}},
      ],
    });
    final e = parseEditionJson(raw);
    expect(e.entries.length, 1);
    expect(e.entries.first.text, 'نَصٌّ');
    expect(e.sections[1], 'Faith');
  });

  test('pinned editions have 64-char sha256', () {
    for (final e in kHadithEditions) {
      expect(e.sha256Hex.length, 64);
    }
  });
}
