import 'package:flutter_test/flutter_test.dart';
import 'package:adhan_dart/adhan_dart.dart';
import 'package:thakkirni/features/prayers/data/location_service.dart';
import 'package:thakkirni/features/prayers/data/prayer_calculation_service.dart';
import 'package:thakkirni/features/prayers/domain/prayer_schedule.dart';

void main() {
  group('PrayerCalculationService', () {
    test('calculates six ordered solar/prayer events for Cairo coordinates', () {
      final service = PrayerCalculationService();
      final schedule = service.calculate(
        coordinates: const DeviceCoordinates(latitude: 30.0444, longitude: 31.2357, timezone: 'Africa/Cairo', countryCode: 'EG'),
        date: DateTime(2026, 11, 11),
        madhab: Madhab.shafi,
      );

      expect(schedule.events, hasLength(6));
      expect(schedule.events.map((event) => event.name), [
        PrayerName.fajr,
        PrayerName.sunrise,
        PrayerName.dhuhr,
        PrayerName.asr,
        PrayerName.maghrib,
        PrayerName.isha,
      ]);
      for (var index = 1; index < schedule.events.length; index++) {
        expect(
          schedule.events[index].time.isAfter(schedule.events[index - 1].time),
          isTrue,
        );
      }
      expect(schedule.nextPrayer.isPrayer, isTrue);
      expect(schedule.coordinatesLabel, '\u200E30.0444°N, 31.2357°E');
    });
  });
}
