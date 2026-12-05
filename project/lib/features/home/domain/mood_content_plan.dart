// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
/// Which sourced content each mood looks up. Nothing here is Quran or hadith
/// text: it is only verse keys, chapter titles and search words. The text
/// itself always comes from the app's own database or from a book bundled in
/// the library, so no wording is typed or invented here.
/// All picks are an automatic selection and stay "pending review" until a
/// named reviewer signs off.
class MoodContentPlan {
  const MoodContentPlan({
    required this.verseKeys,
    required this.keywords,
    this.adhkarChapters = const [],
  });
  final List<String> verseKeys;
  final List<String> keywords;

  /// Exact chapter titles in assets/library/adhkar_nawawi.json (الأذكار
  /// النووية), which is already on the library shelf with its own takhrij.
  final List<String> adhkarChapters;
}

const _kKarb = 'دعاء الكرب';
const _kHamm = 'دعاء اذا إصابه هم أو حزن';
const _kGhalab = 'ما يقول إذا غلبه أمر (حينما يقع مالا يرضاه)';
const _kMusiba =
    'ما يقول عند المصيبة أو إذا رأى (أتاه) ما يكره أو من بلغه وفاة صاحبه';
const _kIstighfar = 'من الاستغفارات النبوية';
const _kTawba = 'صلاة التوبة والاستغفار وما يفعل من أذنب';
const _kIstikhara = 'صلاة الإستخارة لمن هم بالسفر أو أمر آخر';
const _kHamd = 'حمد اللَّهِ تعالى عند بداية وختم كل أمر مهم';
const _kBishara = 'ما يقال عند البشارة بما يسر او اندفاع النقمة';
const _kYujibuhu = 'ذكر من رأى شيء يعجبه';
const _kTasbih = 'ما يقال إذا مر بآية تسبيح';

const moodContentPlans = <String, MoodContentPlan>{
  'Worried': MoodContentPlan(
    verseKeys: ['94:5', '94:6', '9:40', '2:286'],
    keywords: ['الهم', 'الحزن', 'كرب', 'ضيق', 'حسبنا', 'توكل'],
    adhkarChapters: [_kKarb, _kHamm, _kGhalab],
  ),
  'Sad': MoodContentPlan(
    verseKeys: ['3:139', '94:5', '94:6', '13:28'],
    keywords: ['الحزن', 'الهم', 'كرب', 'فرج', 'صبر'],
    adhkarChapters: [_kHamm, _kKarb, _kMusiba],
  ),
  'Guilty': MoodContentPlan(
    verseKeys: ['39:53', '3:135'],
    keywords: ['استغفر', 'التواب', 'توبة', 'ذنب', 'خطيئ'],
    adhkarChapters: [_kIstighfar, _kTawba],
  ),
  'Tired': MoodContentPlan(
    verseKeys: ['2:286', '2:153', '94:6'],
    keywords: ['كسل', 'عجز', 'تعب', 'عافن'],
    adhkarChapters: [_kGhalab, _kHamm, _kKarb],
  ),
  'Hopeful': MoodContentPlan(
    verseKeys: ['65:3', '39:53'],
    keywords: ['رجاء', 'رحمة', 'توكل'],
    adhkarChapters: [_kIstikhara, _kHamd, _kGhalab],
  ),
  'Grateful': MoodContentPlan(
    verseKeys: ['14:7'],
    keywords: ['شكر', 'نعمة', 'الحمد'],
    adhkarChapters: [_kHamd, _kBishara, _kYujibuhu],
  ),
  'Calm': MoodContentPlan(
    verseKeys: ['13:28'],
    keywords: ['طمأن', 'سكين', 'تسبيح', 'سبحان'],
    adhkarChapters: [_kTasbih, _kHamd, _kBishara],
  ),
};
