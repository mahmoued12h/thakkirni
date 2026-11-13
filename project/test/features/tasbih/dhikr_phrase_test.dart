import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/tasbih/domain/dhikr_phrase.dart';

void main() {
  group('Default dhikr phrases', () {
    test('have unique stable identifiers', () {
      final ids = defaultDhikrPhrases.map((phrase) => phrase.id).toSet();
      expect(ids.length, defaultDhikrPhrases.length);
    });

    test('have positive targets', () {
      expect(defaultDhikrPhrases.every((phrase) => phrase.target > 0), isTrue);
    });

    test('include the requested common remembrance phrases', () {
      final texts = defaultDhikrPhrases.map((phrase) => phrase.text).toSet();
      expect(texts, contains('سبحان الله'));
      expect(texts, contains('الحمد لله'));
      expect(texts, contains('الله أكبر'));
      expect(texts, contains('اللهم صل وسلم على نبينا محمد'));
      expect(texts, contains('أستغفر الله وأتوب إليه'));
    });
  });
}
