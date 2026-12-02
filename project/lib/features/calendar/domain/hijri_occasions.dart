// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'hijri_date.dart';

/// Well-known dates on the calculated Hijri calendar. The calculation can be a
/// day off from the official sighting, so the UI always says "approximate".
/// These are labels for dates only; no rulings or reward claims are attached.
class HijriOccasion {
  const HijriOccasion(this.ar, this.en);
  final String ar;
  final String en;
}

List<HijriOccasion> hijriOccasions(HijriDate h, int weekday) {
  final out = <HijriOccasion>[];
  if (h.month == 1 && h.day == 1) out.add(const HijriOccasion('رأس السنة الهجرية', 'Islamic new year'));
  if (h.month == 1 && h.day == 10) out.add(const HijriOccasion('يوم عاشوراء', 'Day of Ashura'));
  if (h.month == 3 && h.day == 12) out.add(const HijriOccasion('المولد النبوي (حسب الحساب)', 'Mawlid (calculated)'));
  if (h.month == 7 && h.day == 27) out.add(const HijriOccasion('ليلة الإسراء والمعراج (حسب الحساب)', 'Isra and Miraj (calculated)'));
  if (h.month == 9 && h.day == 1) out.add(const HijriOccasion('بداية رمضان', 'Start of Ramadan'));
  if (h.month == 10 && h.day == 1) out.add(const HijriOccasion('عيد الفطر', 'Eid al-Fitr'));
  if (h.month == 12 && h.day == 9) out.add(const HijriOccasion('يوم عرفة', 'Day of Arafah'));
  if (h.month == 12 && h.day == 10) out.add(const HijriOccasion('عيد الأضحى', 'Eid al-Adha'));
  if (h.day >= 13 && h.day <= 15 && h.month != 9) {
    out.add(const HijriOccasion('من الأيام البيض', 'One of the white days'));
  }
  // Monday = 1, Thursday = 4 (DateTime.weekday).
  if (weekday == DateTime.monday) out.add(const HijriOccasion('يوم الاثنين', 'Monday'));
  if (weekday == DateTime.thursday) out.add(const HijriOccasion('يوم الخميس', 'Thursday'));
  return out;
}

/// True for dates worth a small marker on the month grid (not plain Mon/Thu).
bool isNotableHijriDay(HijriDate h) =>
    hijriOccasions(h, DateTime.tuesday).isNotEmpty;
