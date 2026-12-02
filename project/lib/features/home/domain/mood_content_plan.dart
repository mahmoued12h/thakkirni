// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
/// Which sourced content each mood looks up. Nothing here is Quran or hadith
/// text: it is only verse keys and search words. The text itself always comes
/// from the app's own database, so no wording is typed or invented here.
/// All picks are an automatic selection and stay "pending review" until a
/// named reviewer signs off.
class MoodContentPlan {
  const MoodContentPlan({required this.verseKeys, required this.keywords});
  final List<String> verseKeys;
  final List<String> keywords;
}

const moodContentPlans = <String, MoodContentPlan>{
  'Worried': MoodContentPlan(
    verseKeys: ['94:5', '94:6', '9:40', '2:286'],
    keywords: ['الهم', 'الحزن', 'كرب', 'ضيق', 'حسبنا', 'توكل'],
  ),
  'Sad': MoodContentPlan(
    verseKeys: ['3:139', '94:5', '94:6', '13:28'],
    keywords: ['الحزن', 'الهم', 'كرب', 'فرج', 'صبر'],
  ),
  'Guilty': MoodContentPlan(
    verseKeys: ['39:53', '3:135'],
    keywords: ['استغفر', 'التواب', 'توبة', 'ذنب', 'خطيئ'],
  ),
  'Tired': MoodContentPlan(
    verseKeys: ['2:286', '2:153', '94:6'],
    keywords: ['كسل', 'عجز', 'تعب', 'عافن'],
  ),
  'Hopeful': MoodContentPlan(
    verseKeys: ['65:3', '39:53'],
    keywords: ['رجاء', 'رحمة', 'توكل'],
  ),
  'Grateful': MoodContentPlan(
    verseKeys: ['14:7'],
    keywords: ['شكر', 'نعمة', 'الحمد'],
  ),
  'Calm': MoodContentPlan(
    verseKeys: ['13:28'],
    keywords: ['طمأن', 'سكين', 'تسبيح', 'سبحان'],
  ),
};
