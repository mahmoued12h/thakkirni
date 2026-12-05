// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
/// The optional check-in options: Arabic label, stored key, emoji.
/// Order runs from settled to heavy so the list never pushes the hard states
/// to the front.
const moodOptions = <(String, String, String)>[
  ('هادئ', 'Calm', '🌿'),
  ('ممتن', 'Grateful', '🤍'),
  ('متفائل', 'Hopeful', '☀️'),
  ('متعب', 'Tired', '🌙'),
  ('قلق', 'Worried', '🫧'),
  ('حزين', 'Sad', '💙'),
  ('مذنب', 'Guilty', '🤲'),
];

/// Short, non-clinical spiritual prompts for the user's optional mood check-in.
/// These are supportive suggestions, not mental-health assessment or treatment.
String moodCompanionMessage(String mood, {required bool arabic}) {
  final messages = <String, (String, String)>{
    'Calm': (
      'الحمد لله على السكينة. خذ دقيقة للحمد، واختر ذكرًا تحب أن تداوم عليه.',
      'Enjoy this moment of calm. Take a minute for gratitude and choose a remembrance to keep close.',
    ),
    'Grateful': (
      'جميل أن تلاحظ النعم. سمِّ ثلاث نعم تشعر بالامتنان لها، ثم احمد الله عليها.',
      'Notice the blessings around you. Name three things you appreciate, then take a moment for gratitude.',
    ),
    'Hopeful': (
      'احتفظ بهذا الأمل، وخطوة صغيرة ثابتة خير من اندفاع ينقطع. ما العمل الطيب الذي تبدأ به اليوم؟',
      'Hold on to that hope. One small, steady good deed can matter more than a burst of effort.',
    ),
    'Tired': (
      'الرفق بنفسك مهم. خذ قسطًا من الراحة إن استطعت، واجعل وردك اليوم يسيرًا بلا مشقة.',
      'Be gentle with yourself. Rest if you can, and let today\'s remembrance be light and manageable.',
    ),
    'Worried': (
      'لا يلزم أن تحل كل شيء الآن. خذ نفسًا هادئًا، واستعن بالله، وابدأ بأقرب خطوة ممكنة.',
      'You do not have to solve everything at once. Take a gentle breath, turn to God, and focus on the next manageable step.',
    ),
    'Guilty': (
      'الشعور بالذنب بداية طريق العودة. لا تيأس من الرحمة: استغفر الله بصدق، واعزم على الخير، وابدأ بعمل صالح صغير الآن.',
      'Feeling guilt can be the start of returning. Do not despair of mercy: seek forgiveness sincerely, resolve to do better, and begin with one small good deed now.',
    ),
    'Sad': (
      'لا بأس أن تمر بيوم ثقيل. امنح نفسك وقتًا، وقرّب منك شخصًا تثق به، واختر دعاءً يعبّر عما في قلبك.',
      'It is okay to have a difficult day. Give yourself time, reach out to someone you trust, and choose a prayer that reflects what is in your heart.',
    ),
  };
  final message = messages[mood];
  if (message == null) {
    return arabic
        ? 'أهلًا بك. اختر ما تشعر به إن أحببت، أو تابع يومك دون تسجيل.'
        : 'Welcome. Check in if you wish, or continue your day without recording anything.';
  }
  return arabic ? message.$1 : message.$2;
}
