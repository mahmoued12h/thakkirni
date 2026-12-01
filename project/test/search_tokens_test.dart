import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/search/domain/arabic_search_normalizer.dart';

void main() {
  test('detached prefix letter is dropped from the query tokens', () {
    expect(searchTokens('و الذين يقولون ربنا'), ['الذين', 'يقولون', 'ربنا']);
  });

  test('a query of only prefix letters is kept', () {
    expect(searchTokens('و'), ['و']);
  });

  test('empty and blank queries give no tokens and never match', () {
    expect(searchTokens('   '), isEmpty);
    expect(searchTextMatches('والذين يقولون ربنا', const []), isFalse);
  });

  test('spaced prefix matches text with the prefix attached', () {
    final stored = normalizeSearchText('وَٱلَّذِينَ يَقُولُونَ رَبَّنَا هَبۡ لَنَا');
    expect(searchTextMatches(stored, searchTokens('و الذين يقولون ربنا')), isTrue);
    expect(searchTextMatches(stored, searchTokens('والذين يقولون ربنا')), isTrue);
  });

  test('diacritics and alef variants are ignored', () {
    final stored = normalizeSearchText('ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ');
    expect(searchTextMatches(stored, searchTokens('الحمد لله رب العالمين')), isTrue);
    expect(searchTextMatches(stored, searchTokens('الْحَمْدُ لِلَّهِ')), isTrue);
  });

  test('a token missing from the text does not match', () {
    final stored = normalizeSearchText('الحمد لله رب العالمين');
    expect(searchTextMatches(stored, searchTokens('الحمد للرحمن')), isFalse);
  });
}
