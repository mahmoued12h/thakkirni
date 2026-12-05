// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// One reciter the user can download. Adding or removing a reciter means
/// editing only this list: downloads, the manager screen and the credit lines
/// all read from it, and each reciter's files live in their own folder so one
/// can be removed without touching the others.
///
/// Audio source: EveryAyah.com per-ayah files. EveryAyah states no licence.
/// Copyright in each recitation stays with the reciter or the rights holder,
/// who can ask for it to be removed; it is removed on request. These four were
/// chosen by the app's owner after the licence risk was explained to him.
class Reciter {
  const Reciter({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.folder,
    required this.bitrateKbps,
    this.note,
    this.pendingCheck = false,
  });

  final String id;
  final String nameAr;
  final String nameEn;

  /// Folder name on EveryAyah.
  final String folder;
  final int bitrateKbps;
  final String? note;

  /// True while the edition is still being checked for sections read by other
  /// voices. Such a reciter is never labelled a complete recitation.
  final bool pendingCheck;

  String urlFor(int surah, int ayah) =>
      'https://everyayah.com/data/$folder/${ayahFileName(surah, ayah)}';
}

String ayahFileName(int surah, int ayah) =>
    '${surah.toString().padLeft(3, '0')}${ayah.toString().padLeft(3, '0')}.mp3';

const kReciters = <Reciter>[
  Reciter(
    id: 'husary',
    nameAr: 'محمود خليل الحصري',
    nameEn: 'Mahmoud Khalil Al-Husary',
    folder: 'Husary_128kbps',
    bitrateKbps: 128,
  ),
  Reciter(
    id: 'abdulbasit',
    nameAr: 'عبد الباسط عبد الصمد (مرتل)',
    nameEn: 'Abdul Basit Abdus-Samad (Murattal)',
    folder: 'Abdul_Basit_Murattal_192kbps',
    bitrateKbps: 192,
  ),
  Reciter(
    id: 'dossary',
    nameAr: 'ياسر الدوسري',
    nameEn: 'Yasser Ad-Dussary',
    folder: 'Yasser_Ad-Dussary_128kbps',
    bitrateKbps: 128,
  ),
  Reciter(
    id: 'minshawi',
    nameAr: 'محمد صديق المنشاوي (مرتل)',
    nameEn: 'Mohamed Siddiq Al-Minshawi (Murattal)',
    folder: 'Minshawy_Murattal_128kbps',
    bitrateKbps: 128,
    pendingCheck: true,
    note: 'قيد التحقق: النسخة المتداولة قد تحتوي مقاطع بأصوات قراء آخرين، فلا تُعد ختمة كاملة بصوته حتى يتم التأكد.',
  ),
  Reciter(
    id: 'abdulbasit_mujawwad',
    nameAr: 'عبد الباسط عبد الصمد (مجوّد)',
    nameEn: 'Abdul Basit Abdus-Samad (Mujawwad)',
    folder: 'Abdul_Basit_Mujawwad_128kbps',
    bitrateKbps: 128,
  ),
  Reciter(
    id: 'minshawi_mujawwad',
    nameAr: 'محمد صديق المنشاوي (مجوّد)',
    nameEn: 'Mohamed Siddiq Al-Minshawi (Mujawwad)',
    folder: 'Minshawy_Mujawwad_192kbps',
    bitrateKbps: 192,
  ),
  Reciter(
    id: 'husary_mujawwad',
    nameAr: 'محمود خليل الحصري (مجوّد)',
    nameEn: 'Mahmoud Khalil Al-Husary (Mujawwad)',
    folder: 'Husary_128kbps_Mujawwad',
    bitrateKbps: 128,
  ),
  Reciter(
    id: 'muaiqly',
    nameAr: 'ماهر المعيقلي',
    nameEn: 'Maher Al-Muaiqly',
    folder: 'MaherAlMuaiqly128kbps',
    bitrateKbps: 128,
  ),
  Reciter(
    id: 'sudais',
    nameAr: 'عبد الرحمن السديس',
    nameEn: 'Abdulrahman As-Sudais',
    folder: 'Abdurrahmaan_As-Sudais_192kbps',
    bitrateKbps: 192,
  ),
  Reciter(
    id: 'shuraym',
    nameAr: 'سعود الشريم',
    nameEn: 'Saud Ash-Shuraym',
    folder: 'Saood_ash-Shuraym_128kbps',
    bitrateKbps: 128,
  ),
  Reciter(
    id: 'hudhaify',
    nameAr: 'علي الحذيفي',
    nameEn: 'Ali Al-Hudhaify',
    folder: 'Hudhaify_128kbps',
    bitrateKbps: 128,
  ),
];

/// Ayah counts per surah (index 0 is surah 1); the total is 6236.
const List<int> kAyahCounts = [
  7,
  286,
  200,
  176,
  120,
  165,
  206,
  75,
  129,
  109,
  123,
  111,
  43,
  52,
  99,
  128,
  111,
  110,
  98,
  135,
  112,
  78,
  118,
  64,
  77,
  227,
  93,
  88,
  69,
  60,
  34,
  30,
  73,
  54,
  45,
  83,
  182,
  88,
  75,
  85,
  54,
  53,
  89,
  59,
  37,
  35,
  38,
  29,
  18,
  45,
  60,
  49,
  62,
  55,
  78,
  96,
  29,
  22,
  24,
  13,
  14,
  11,
  11,
  18,
  12,
  12,
  30,
  52,
  52,
  44,
  28,
  28,
  20,
  56,
  40,
  31,
  50,
  40,
  46,
  42,
  29,
  19,
  36,
  25,
  22,
  17,
  19,
  26,
  30,
  20,
  15,
  21,
  11,
  8,
  8,
  19,
  5,
  8,
  8,
  11,
  11,
  8,
  3,
  9,
  5,
  4,
  7,
  3,
  6,
  3,
  5,
  4,
  5,
  6,
];

/// Credit line shown for every reciter on the sources page and the manager.
String creditLine(Reciter r) =>
    'التلاوة: ${r.nameAr}. المصدر: EveryAyah.com. حقوق التسجيل لصاحبها ولا يوجد ترخيص معلن من المصدر؛ تُحذف عند أي طلب.';
