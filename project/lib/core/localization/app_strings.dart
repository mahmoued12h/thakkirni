// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/widgets.dart';

class AppStrings {
  const AppStrings(this.locale);
  final Locale locale;
  bool get isArabic => locale.languageCode == 'ar';

  static AppStrings of(BuildContext context) =>
      AppStrings(Localizations.localeOf(context));

  String get language => isArabic ? 'اللغة' : 'Language';
  String get settings => isArabic ? 'الإعدادات' : 'Settings';
  String get arabic => 'العربية';
  String get english => 'English';
  String get home => isArabic ? 'الرئيسية' : 'Home';
  String get tasbih => isArabic ? 'السبحة والسجل' : 'Tasbih & Log';
  String get quran => isArabic ? 'المصحف الشريف' : 'The Holy Quran';
  String get athkar => isArabic ? 'الأذكار والأدعية' : 'Athkar & Duas';
  String get prayers => isArabic ? 'الصلاة والأذان' : 'Prayer & Adhan';
  String get qibla => isArabic ? 'اتجاه القبلة' : 'Qibla Direction';
  String get calendar => isArabic ? 'التقويم الهجري' : 'Hijri Calendar';
  String get chooseLanguage => isArabic ? 'اختر لغة التطبيق' : 'Choose app language';
  String get languageSaved => isArabic ? 'سيتم حفظ اختيارك تلقائيًا' : 'Your choice is saved automatically';
  String get languageArabicDescription => isArabic ? 'واجهة عربية كاملة باتجاه من اليمين إلى اليسار.' : 'Arabic interface with right-to-left layout.';
  String get languageEnglishDescription => isArabic ? 'واجهة إنجليزية باتجاه من اليسار إلى اليمين.' : 'English interface with left-to-right layout.';
  String get greeting => isArabic ? 'اجعل لسانك رطبًا بذكر الله' : 'Keep your tongue moist with the remembrance of Allah';
  String get nextPrayer => isArabic ? 'الصلاة القادمة' : 'Next prayer';
  String get dailyHadith => isArabic ? 'حديث اليوم' : 'Hadith of the day';
  String get currentDhikr => isArabic ? 'الذكر الحالي' : 'Current dhikr';
  String get tapToCount => isArabic ? 'اضغط للتسبيح' : 'Tap to count';
  String get addDhikr => isArabic ? 'إضافة ذكر' : 'Add dhikr';
  String get save => isArabic ? 'حفظ' : 'Save';
  String get cancel => isArabic ? 'إلغاء' : 'Cancel';
  String get delete => isArabic ? 'حذف' : 'Delete';
  String get qiblaHint => isArabic ? 'فعّل الموقع والبوصلة لعرض اتجاه القبلة بدقة.' : 'Enable location and compass to show the Qibla direction accurately.';
  String get settingsTitle => isArabic ? 'إعدادات التطبيق' : 'App settings';
}

String appText(BuildContext context, String arabic, String english) =>
    Localizations.localeOf(context).languageCode == 'ar' ? arabic : english;
