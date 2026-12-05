import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/calendar/domain/hijri_date.dart';
import 'package:thakkirni/features/calendar/domain/hijri_occasions.dart';

void main() {
  test('1 Ramadan is labelled', () {
    final o = hijriOccasions(const HijriDate(year: 1448, month: 9, day: 1), DateTime.tuesday);
    expect(o.any((e) => e.en == 'Start of Ramadan'), isTrue);
  });
  test('Monday gets a fasting-day label', () {
    final o = hijriOccasions(const HijriDate(year: 1448, month: 5, day: 2), DateTime.monday);
    expect(o.any((e) => e.en == 'Monday'), isTrue);
  });
  test('Arafah and Eid al-Adha dates', () {
    expect(hijriOccasions(const HijriDate(year: 1447, month: 12, day: 9), DateTime.tuesday).first.en, 'Day of Arafah');
    expect(hijriOccasions(const HijriDate(year: 1447, month: 12, day: 10), DateTime.tuesday).first.en, 'Eid al-Adha');
  });
  test('conversion is sane for a known date (2026-12-01 is in Jumada I or II 1448)', () {
    final h = HijriDate.fromGregorian(DateTime(2026, 12, 1));
    expect(h.year, 1448);
    expect(h.month, inInclusiveRange(5, 6));
  });
}
