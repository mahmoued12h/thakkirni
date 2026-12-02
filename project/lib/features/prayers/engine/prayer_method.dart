// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:adhan_dart/adhan_dart.dart';

/// Calculation methods the app offers. Angles come from the adhan_dart library
/// (the same published parameters used by most prayer-time software).
enum PrayerMethod {
  egyptian('Egyptian General Authority of Survey', 'الهيئة المصرية العامة للمساحة'),
  muslimWorldLeague('Muslim World League', 'رابطة العالم الإسلامي'),
  ummAlQura('Umm al-Qura, Makkah', 'أم القرى، مكة المكرمة'),
  northAmerica('ISNA (North America)', 'أمريكا الشمالية (ISNA)'),
  karachi('Univ. of Islamic Sciences, Karachi', 'جامعة العلوم الإسلامية، كراتشي'),
  moonsighting('Moonsighting Committee', 'لجنة رؤية الهلال'),
  dubai('Dubai', 'دبي'),
  kuwait('Kuwait', 'الكويت'),
  qatar('Qatar', 'قطر'),
  gulfRegion('Gulf Region', 'منطقة الخليج'),
  jordan('Jordan (Awqaf)', 'الأردن (الأوقاف)'),
  singapore('Singapore / Malaysia', 'سنغافورة / ماليزيا'),
  indonesian('Indonesia (Kemenag)', 'إندونيسيا (وزارة الشؤون الدينية)'),
  turkiye('Turkiye (Diyanet)', 'تركيا (ديانت)'),
  morocco('Morocco', 'المغرب'),
  algerian('Algeria', 'الجزائر'),
  tunisia('Tunisia', 'تونس'),
  france('France (UOIF)', 'فرنسا (UOIF)'),
  russia('Russia', 'روسيا'),
  portugal('Portugal', 'البرتغال'),
  tehran('Tehran (Geophysics)', 'طهران (معهد الجيوفيزياء)'),
  jafari('Jafari (Qum)', 'الجعفري (قم)');

  const PrayerMethod(this.nameEn, this.nameAr);
  final String nameEn;
  final String nameAr;

  CalculationParameters params() {
    switch (this) {
      case PrayerMethod.egyptian:
        return CalculationMethodParameters.egyptian();
      case PrayerMethod.muslimWorldLeague:
        return CalculationMethodParameters.muslimWorldLeague();
      case PrayerMethod.ummAlQura:
        return CalculationMethodParameters.ummAlQura();
      case PrayerMethod.northAmerica:
        return CalculationMethodParameters.northAmerica();
      case PrayerMethod.karachi:
        return CalculationMethodParameters.karachi();
      case PrayerMethod.moonsighting:
        return CalculationMethodParameters.moonsightingCommittee();
      case PrayerMethod.dubai:
        return CalculationMethodParameters.dubai();
      case PrayerMethod.kuwait:
        return CalculationMethodParameters.kuwait();
      case PrayerMethod.qatar:
        return CalculationMethodParameters.qatar();
      case PrayerMethod.gulfRegion:
        return CalculationMethodParameters.gulfRegion();
      case PrayerMethod.jordan:
        return CalculationMethodParameters.jordan();
      case PrayerMethod.singapore:
        return CalculationMethodParameters.singapore();
      case PrayerMethod.indonesian:
        return CalculationMethodParameters.indonesian();
      case PrayerMethod.turkiye:
        return CalculationMethodParameters.turkiye();
      case PrayerMethod.morocco:
        return CalculationMethodParameters.morocco();
      case PrayerMethod.algerian:
        return CalculationMethodParameters.algerian();
      case PrayerMethod.tunisia:
        return CalculationMethodParameters.tunisia();
      case PrayerMethod.france:
        return CalculationMethodParameters.france();
      case PrayerMethod.russia:
        return CalculationMethodParameters.russia();
      case PrayerMethod.portugal:
        return CalculationMethodParameters.portugal();
      case PrayerMethod.tehran:
        return CalculationMethodParameters.tehran();
      case PrayerMethod.jafari:
        return CalculationMethodParameters.jafari();
    }
  }

  static PrayerMethod? byName(String? name) {
    for (final m in values) {
      if (m.name == name) return m;
    }
    return null;
  }
}

/// A suggestion only: the user can always change it. Countries not listed fall
/// back to the Muslim World League. Where a country has several practices the
/// choice is the most widely used official one; the app says "suggested".
PrayerMethod suggestMethodForCountry(String? isoCode) {
  switch ((isoCode ?? '').toUpperCase()) {
    case 'EG':
    case 'SD':
    case 'SS':
    case 'LY':
    case 'SY':
    case 'LB':
    case 'IQ':
    case 'PS':
      return PrayerMethod.egyptian;
    case 'SA':
    case 'YE':
      return PrayerMethod.ummAlQura;
    case 'AE':
      return PrayerMethod.dubai;
    case 'QA':
      return PrayerMethod.qatar;
    case 'KW':
      return PrayerMethod.kuwait;
    case 'BH':
    case 'OM':
      return PrayerMethod.gulfRegion;
    case 'JO':
      return PrayerMethod.jordan;
    case 'US':
    case 'CA':
      return PrayerMethod.northAmerica;
    case 'PK':
    case 'BD':
    case 'IN':
    case 'AF':
      return PrayerMethod.karachi;
    case 'SG':
    case 'MY':
    case 'BN':
      return PrayerMethod.singapore;
    case 'ID':
      return PrayerMethod.indonesian;
    case 'TR':
      return PrayerMethod.turkiye;
    case 'MA':
      return PrayerMethod.morocco;
    case 'DZ':
      return PrayerMethod.algerian;
    case 'TN':
      return PrayerMethod.tunisia;
    case 'FR':
      return PrayerMethod.france;
    case 'RU':
      return PrayerMethod.russia;
    case 'PT':
      return PrayerMethod.portugal;
    case 'IR':
      return PrayerMethod.tehran;
    case 'GB':
      return PrayerMethod.moonsighting;
    default:
      return PrayerMethod.muslimWorldLeague;
  }
}

/// How Fajr/Isha are handled when the sun does not reach the twilight angle.
enum HighLatitudeChoice {
  automatic('Automatic', 'تلقائي'),
  middleOfTheNight('Middle of the night', 'منتصف الليل'),
  seventhOfTheNight('One-seventh of the night', 'سُبع الليل'),
  twilightAngle('Angle-based', 'حسب الزاوية');

  const HighLatitudeChoice(this.nameEn, this.nameAr);
  final String nameEn;
  final String nameAr;

  static HighLatitudeChoice? byName(String? name) {
    for (final m in values) {
      if (m.name == name) return m;
    }
    return null;
  }
}
