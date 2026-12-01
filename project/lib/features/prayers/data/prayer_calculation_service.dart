import 'package:adhan_dart/adhan_dart.dart';
import '../domain/prayer_schedule.dart';
import 'location_service.dart';

/// All calculations are performed on-device. The library returns UTC DateTimes;
/// convert them to device-local time before displaying or scheduling reminders.
class PrayerCalculationService {
  PrayerSchedule calculate({
    required DeviceCoordinates coordinates,
    required DateTime date,
    Madhab madhab = Madhab.shafi,
  }) {
    final adhanCoordinates = Coordinates(
      coordinates.latitude,
      coordinates.longitude,
    );
    final params = CalculationMethodParameters.egyptian()..madhab = madhab;

    final today = _calculateDay(adhanCoordinates, date, params);
    final tomorrow = _calculateDay(
      adhanCoordinates,
      DateTime(date.year, date.month, date.day + 1),
      params,
    );

    final now = DateTime.now();
    final prayerEvents = today.where((event) => event.isPrayer).toList();
    final next = prayerEvents.where((event) => event.time.isAfter(now));
    final nextPrayer = next.isNotEmpty
        ? next.first
        : tomorrow.firstWhere((event) => event.name == PrayerName.fajr);

    return PrayerSchedule(
      events: List.unmodifiable(today),
      nextPrayer: nextPrayer,
      coordinatesLabel: coordinates.label,
      latitude: coordinates.latitude,
      longitude: coordinates.longitude,
      calculatedAt: now,
      accuracyMeters: coordinates.accuracyMeters,
      isMocked: coordinates.isMocked,
      manualName: coordinates.manualName,
    );
  }

  List<PrayerEvent> _calculateDay(
    Coordinates coordinates,
    DateTime date,
    CalculationParameters params,
  ) {
    final times = PrayerTimes(
      coordinates: coordinates,
      date: date,
      calculationParameters: params,
      precision: true,
    );

    DateTime local(DateTime value) => value.toLocal();

    return [
      PrayerEvent(name: PrayerName.fajr, time: local(times.fajr), isPrayer: true),
      PrayerEvent(name: PrayerName.sunrise, time: local(times.sunrise), isPrayer: false),
      PrayerEvent(name: PrayerName.dhuhr, time: local(times.dhuhr), isPrayer: true),
      PrayerEvent(name: PrayerName.asr, time: local(times.asr), isPrayer: true),
      PrayerEvent(name: PrayerName.maghrib, time: local(times.maghrib), isPrayer: true),
      PrayerEvent(name: PrayerName.isha, time: local(times.isha), isPrayer: true),
    ];
  }
}
