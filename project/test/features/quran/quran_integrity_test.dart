import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/quran/domain/quran_bundle.dart';

void main() {
  group('Arabic Quran search normalization', () {
    test('removes tashkeel and normalizes alef variants without changing source text', () {
      expect(normalizeArabicSearch('إِنَّ اللَّهَ'), 'ان الله');
      expect(normalizeArabicSearch('ٱلرَّحْمَٰن'), 'الرحمن');
    });
  });

  group('Quran bundle integrity', () {
    test('rejects an incomplete bundle structurally', () {
      const bundle = QuranBundle(
        manifest: QuranBundleManifest(
          sourceId: 'test', publisher: 'test', edition: 'test', license: 'test',
          sourceUrl: 'https://example.invalid', expectedSha256: 'not-a-hash', editorReviewed: false,
        ),
        chapters: [],
        ayahs: [],
      );
      expect(bundle.structuralCountsMatch, isFalse);
      expect(bundle.isPublishable, isFalse);
    });
  });
}
