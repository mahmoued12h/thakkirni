import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/search/domain/arabic_search_normalizer.dart';

void main() {
  group('normalizeSearchText', () {
    test('removes tashkeel and tatweel', () {
      expect(normalizeSearchText('بِسْمِ اللّٰهِ'), 'بسم الله');
      expect(normalizeSearchText('السَّــــلامُ'), 'السلام');
    });

    test('normalizes alef and ya variants', () {
      expect(normalizeSearchText('إلى آيات أُخرى'), 'الي ايات اخري');
    });

    test('collapses whitespace and trims', () {
      expect(normalizeSearchText('  نور   على   نور  '), 'نور علي نور');
    });
  });
}
