import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/home/domain/mood_adhkar_picker.dart';
import 'package:thakkirni/features/home/domain/mood_content_plan.dart';
import 'package:thakkirni/features/home/domain/mood_hadiths.dart';

void main() {
  final raw = File('assets/library/adhkar_nawawi.json').readAsStringSync();
  final sections =
      (jsonDecode(raw) as Map<String, dynamic>)['sections'] as List<dynamic>;

  test('every mood gets sourced remembrances from the bundled book', () {
    for (final entry in moodContentPlans.entries) {
      final picks = pickMoodAdhkar(
        sections,
        entry.value.adhkarChapters,
        limit: 3,
      );
      expect(picks, isNotEmpty, reason: entry.key);
      for (final pick in picks) {
        expect(pick.text.trim(), isNotEmpty, reason: entry.key);
        expect(pick.source.trim(), isNotEmpty, reason: entry.key);
        expect(pick.text.contains('﴿'), isFalse, reason: entry.key);
      }
    }
  });

  test('picks skip instructional prose and Quranic verses', () {
    expect(
      isRecitableDhikr('اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ'),
      isTrue,
    );
    expect(isRecitableDhikr('يصلي ركعتين من غير الفريضة'), isFalse);
    expect(isRecitableDhikr('يحسن الوضوء (ويأتي بأذكاره)'), isFalse);
    expect(
      isRecitableDhikr('﴿إِنَّا لِلَّهِ وَإِنَّا إِلَيْهِ رَاجِعُونَ﴾'),
      isFalse,
    );
    expect(isRecitableDhikr(''), isFalse);
  });

  test('repeated texts appear once even across chapters', () {
    final picks = pickMoodAdhkar(sections, const [
      'حمد اللَّهِ تعالى عند بداية وختم كل أمر مهم',
      'ما يقال عند البشارة بما يسر او اندفاع النقمة',
    ], limit: 6);
    final texts = picks.map((p) => p.text).toList();
    expect(texts.length, texts.toSet().length);
  });

  test('a hadith is only used when its grade is authentic or good', () {
    expect(isAuthenticGrade('في صحيح البخاري'), isTrue);
    expect(isAuthenticGrade('صحيح'), isTrue);
    expect(isAuthenticGrade('حسن'), isTrue);
    expect(isAuthenticGrade('ضعيف'), isFalse);
    expect(isAuthenticGrade('موضوع'), isFalse);
    expect(isAuthenticGrade(''), isFalse);
  });

  test('shortSource keeps the first two references', () {
    expect(
      shortSource('صحيح البخاري: 6345 | صحيح مسلم: 2730 | سنن الترمذي: 3435'),
      'صحيح البخاري: 6345 · صحيح مسلم: 2730',
    );
    expect(shortSource(''), '');
  });

  test('a remembrance is dropped when the hadith carries the same words', () {
    final worried = moodHadiths['Worried']!;
    final karb = pickMoodAdhkar(sections, const ['دعاء الكرب'], limit: 1).first;
    expect(
      worried.any((h) => isCoveredByHadith(karb.text, h.text)),
      isTrue,
      reason: 'the dua of al-karb is inside the Bukhari hadith of this state',
    );
    expect(isCoveredByHadith('اللَّهُ أَكْبَرُ', worried.first.text), isFalse);
  });
}
