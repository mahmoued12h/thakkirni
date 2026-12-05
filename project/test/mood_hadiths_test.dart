import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/home/domain/mood_content_plan.dart';
import 'package:thakkirni/features/home/domain/mood_hadiths.dart';

void main() {
  test('every state has at least one hadith', () {
    for (final mood in moodContentPlans.keys) {
      final list = moodHadiths[mood];
      expect(list, isNotNull, reason: mood);
      expect(list!, isNotEmpty, reason: mood);
      expect(list.length, lessThanOrEqualTo(2), reason: mood);
    }
  });

  test('hadith texts are complete and clean', () {
    final seen = <String>{};
    for (final entry in moodHadiths.entries) {
      for (final hadith in entry.value) {
        expect(hadith.text.trim(), isNotEmpty, reason: entry.key);
        expect(hadith.text.contains('\uFFFD'), isFalse, reason: entry.key);
        expect(hadith.text.length, greaterThan(80), reason: entry.key);
        expect(hadith.text.length, lessThan(900), reason: entry.key);
        expect(
          seen.add(hadith.text),
          isTrue,
          reason: 'repeated text in ${entry.key}',
        );
      }
    }
  });

  test('takhrij names the collection and the hadith number', () {
    final bukhari = moodHadiths['Calm']!.first;
    expect(bukhari.collectionAr, 'صحيح البخاري');
    expect(bukhari.takhrij(arabic: true), 'صحيح البخاري · حديث 6406');
    expect(bukhari.takhrij(arabic: false), 'Sahih al-Bukhari · hadith 6406');
  });

  test('only Bukhari and Muslim are used, so no grade is claimed', () {
    for (final list in moodHadiths.values) {
      for (final hadith in list) {
        expect(['صحيح البخاري', 'صحيح مسلم'], contains(hadith.collectionAr));
      }
    }
  });
}
