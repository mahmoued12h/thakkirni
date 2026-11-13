import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/calendar/domain/hijri_date.dart';

void main() {
  group('HijriDate arithmetic conversion', () {
    test('converts the known beginning of Ramadan 1445 approximately', () {
      final date = HijriDate.fromGregorian(DateTime(2024, 3, 11));
      expect(date.year, 1445);
      expect(date.month, 9);
      expect(date.day, 1);
    });

    test('converts the known beginning of Ramadan 1446 approximately', () {
      final date = HijriDate.fromGregorian(DateTime(2025, 3, 1));
      expect(date.year, 1446);
      expect(date.month, 9);
      expect(date.day, 1);
    });

    test('exposes all twelve localized month names', () {
      expect(HijriDate.monthNamesAr, hasLength(12));
      expect(HijriDate.monthNamesEn, hasLength(12));
      expect(
        const HijriDate(year: 1448, month: 6, day: 2).monthName(arabic: true),
        'جمادى الآخرة',
      );
    });
  });
}
