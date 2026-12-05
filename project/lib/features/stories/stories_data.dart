// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// One entry of the stories index. It only points to where the story appears
/// in the Quran. The app adds no narration of its own; the reader shows the
/// Mushaf text. Verse ranges were checked against the bundled Tanzil text.
class StoryRef {
  const StoryRef(this.titleAr, this.titleEn, this.surah, this.fromAyah, this.toAyah);
  final String titleAr;
  final String titleEn;
  final int surah;
  final int fromAyah;
  final int toAyah;
}

const storyIndex = <StoryRef>[
  StoryRef('آدم عليه السلام', 'Adam', 2, 30, 39),
  StoryRef('نوح عليه السلام', 'Nuh', 11, 25, 48),
  StoryRef('هود عليه السلام وعاد', 'Hud and Aad', 11, 50, 60),
  StoryRef('صالح عليه السلام وثمود', 'Salih and Thamud', 7, 73, 79),
  StoryRef('إبراهيم عليه السلام', 'Ibrahim', 21, 51, 70),
  StoryRef('لوط عليه السلام', 'Lut', 11, 77, 83),
  StoryRef('شعيب عليه السلام ومدين', 'Shuayb and Madyan', 11, 84, 95),
  StoryRef('يوسف عليه السلام (سورة يوسف)', 'Yusuf (Surah Yusuf)', 12, 1, 111),
  StoryRef('موسى عليه السلام وفرعون', 'Musa and Firawn', 28, 3, 43),
  StoryRef('طالوت وجالوت', 'Talut and Jalut', 2, 246, 251),
  StoryRef('سليمان وداود عليهما السلام', 'Sulayman and Dawud', 27, 15, 44),
  StoryRef('أيوب عليه السلام', 'Ayyub', 38, 41, 44),
  StoryRef('يونس عليه السلام', 'Yunus', 37, 139, 148),
  StoryRef('مريم عليها السلام', 'Maryam', 19, 16, 36),
  StoryRef('أصحاب الكهف', 'People of the Cave', 18, 9, 26),
  StoryRef('ذو القرنين', 'Dhul-Qarnayn', 18, 83, 98),
  StoryRef('لقمان وحكمته', 'Luqman', 31, 12, 19),
  StoryRef('أصحاب الفيل', 'People of the Elephant', 105, 1, 5),
];
