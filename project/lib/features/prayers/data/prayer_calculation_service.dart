// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:adhan_dart/adhan_dart.dart' show Madhab, Prayer;
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/prayer_schedule.dart';
import '../engine/prayer_engine.dart';
import '../engine/prayer_method.dart';
import 'location_service.dart';
import 'prayer_settings_store.dart';

bool _tzReady = false;

/// All calculations are performed on-device. Times are returned in the
/// timezone of the place (daylight saving included), not the phone's zone.
class PrayerCalculationService {
  /// [date] is the civil date at the place; when null it is today at the place
  /// plus [dayOffset] days.
  PrayerSchedule calculate({
    required DeviceCoordinates coordinates,
    DateTime? date,
    int dayOffset = 0,
    Madhab madhab = Madhab.shafi,
  }) {
    if (!_tzReady) {
      tz_data.initializeTimeZones();
      _tzReady = true;
    }
    var zoneName = coordinates.timezone ?? tz.local.name;
    try {
      tz.getLocation(zoneName);
    } catch (_) {
      zoneName = 'UTC';
    }
    final location = tz.getLocation(zoneName);
    final placeNow = tz.TZDateTime.now(location);
    final base = date ?? tz.TZDateTime(location, placeNow.year, placeNow.month, placeNow.day + dayOffset);

    final method = PrayerSettingsStore.method ?? suggestMethodForCountry(coordinates.countryCode);
    final settings = PrayerSettings(
      method: method,
      madhab: madhab,
      highLatitude: PrayerSettingsStore.highLatitude,
      minuteAdjustments: Map<Prayer, int>.of(PrayerSettingsStore.adjustments),
    );

    DayTimes day(int offset) {
      final d = DateTime.utc(base.year, base.month, base.day + offset);
      return calculateDay(
        latitude: coordinates.latitude,
        longitude: coordinates.longitude,
        timezoneName: zoneName,
        year: d.year,
        month: d.month,
        day: d.day,
        settings: settings,
      );
    }

    List<PrayerEvent> events(DayTimes t) => [
          PrayerEvent(name: PrayerName.fajr, time: t.fajr, isPrayer: true),
          PrayerEvent(name: PrayerName.sunrise, time: t.sunrise, isPrayer: false),
          PrayerEvent(name: PrayerName.dhuhr, time: t.dhuhr, isPrayer: true),
          PrayerEvent(name: PrayerName.asr, time: t.asr, isPrayer: true),
          PrayerEvent(name: PrayerName.maghrib, time: t.maghrib, isPrayer: true),
          PrayerEvent(name: PrayerName.isha, time: t.isha, isPrayer: true),
        ];

    final today = events(day(0));
    final tomorrow = events(day(1));
    final now = DateTime.now();
    final upcoming = today.where((e) => e.isPrayer && e.time.isAfter(now));
    final nextPrayer = upcoming.isNotEmpty ? upcoming.first : tomorrow.firstWhere((e) => e.name == PrayerName.fajr);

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
      timezoneName: zoneName,
      countryCode: coordinates.countryCode,
      methodAr: method.nameAr,
      methodIsSuggested: PrayerSettingsStore.method == null,
    );
  }
}
