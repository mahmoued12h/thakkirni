// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
/// Arithmetic Islamic civil-calendar conversion.
/// This is an estimate and must not be used to determine religious observances.
class HijriDate {
  const HijriDate({required this.year, required this.month, required this.day});

  final int year;
  final int month;
  final int day;

  static const List<String> monthNamesAr = [
    'محرّم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
    'رجب', 'شعبان', 'رمضان', 'شوّال', 'ذو القعدة', 'ذو الحجة',
  ];
  static const List<String> monthNamesEn = [
    'Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Jumada al-Ula',
    'Jumada al-Akhirah', 'Rajab', "Sha'ban", 'Ramadan', 'Shawwal',
    'Dhu al-Qadah', 'Dhu al-Hijjah',
  ];

  String monthName({required bool arabic}) =>
      (arabic ? monthNamesAr : monthNamesEn)[month - 1];

  /// [offsetDays] shifts the calculation by a day or two so the user can line
  /// it up with what his mosque and his country actually follow. The arithmetic
  /// calendar is an estimate; the offset is the honest way to correct it
  /// without claiming the app knows the sighting.
  factory HijriDate.fromGregorian(DateTime date, {int offsetDays = 0}) {
    final d = offsetDays == 0 ? date : date.add(Duration(days: offsetDays));
    final jd = _gregorianToJulianDay(d.year, d.month, d.day);
    final year = ((30 * (jd - 1948439) + 10646) / 10631).floor();
    var month = ((jd - _islamicToJulianDay(year, 1, 1) + 1) / 29.5).ceil();
    month = month.clamp(1, 12);
    final day = jd - _islamicToJulianDay(year, month, 1) + 1;
    return HijriDate(year: year, month: month, day: day);
  }

  static int _gregorianToJulianDay(int year, int month, int day) {
    final a = ((14 - month) / 12).floor();
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day + ((153 * m + 2) / 5).floor() + 365 * y +
        (y / 4).floor() - (y / 100).floor() + (y / 400).floor() - 32045;
  }

  static int _islamicToJulianDay(int year, int month, int day) =>
      day + (29.5 * (month - 1)).ceil() + (year - 1) * 354 +
      ((3 + 11 * year) / 30).floor() + 1948439;
}
