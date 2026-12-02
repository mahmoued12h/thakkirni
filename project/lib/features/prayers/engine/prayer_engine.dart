// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:math' as math;
import 'package:adhan_dart/adhan_dart.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../calendar/domain/hijri_date.dart';
import 'prayer_method.dart';

class PrayerSettings {
  const PrayerSettings({
    required this.method,
    this.madhab = Madhab.shafi,
    this.highLatitude = HighLatitudeChoice.automatic,
    this.minuteAdjustments = const {},
  });

  final PrayerMethod method;
  final Madhab madhab;
  final HighLatitudeChoice highLatitude;

  /// Per-prayer correction in minutes (fajr, sunrise, dhuhr, asr, maghrib, isha).
  final Map<Prayer, int> minuteAdjustments;
}

class DayTimes {
  const DayTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
    required this.location,
  });

  final tz.TZDateTime fajr;
  final tz.TZDateTime sunrise;
  final tz.TZDateTime dhuhr;
  final tz.TZDateTime asr;
  final tz.TZDateTime maghrib;
  final tz.TZDateTime isha;
  final tz.Location location;

  List<tz.TZDateTime> get all => [fajr, sunrise, dhuhr, asr, maghrib, isha];
}

/// Umm al-Qura (Makkah) practice: Isha is 90 minutes after Maghrib, and 120
/// minutes in Ramadan. The Hijri month here comes from the arithmetic
/// calendar, which can differ by a day from the official Umm al-Qura
/// calendar, so the first and last day of Ramadan may be off.
bool ummAlQuraRamadanIshaApplies(PrayerMethod method, int hijriMonth) =>
    method == PrayerMethod.ummAlQura && hijriMonth == 9;

const int ummAlQuraRamadanIshaMinutes = 120;

/// Calculates one civil day of prayer times for a place.
/// [timezoneName] is an IANA id (for example Europe/London). The civil date
/// (y, m, d) is the date at that place, so daylight saving time is applied by
/// the timezone database, not by the phone's own zone.
/// The timezone database must be initialised by the caller.
DayTimes calculateDay({
  required double latitude,
  required double longitude,
  required String timezoneName,
  required int year,
  required int month,
  required int day,
  required PrayerSettings settings,
}) {
  final location = tz.getLocation(timezoneName);
  final coordinates = Coordinates(latitude, longitude);
  final params = settings.method.params()..madhab = settings.madhab;
  switch (settings.highLatitude) {
    case HighLatitudeChoice.automatic:
      params.highLatitudeRule = HighLatitudeRule.recommended(coordinates);
      break;
    case HighLatitudeChoice.middleOfTheNight:
      params.highLatitudeRule = HighLatitudeRule.middleOfTheNight;
      break;
    case HighLatitudeChoice.seventhOfTheNight:
      params.highLatitudeRule = HighLatitudeRule.seventhOfTheNight;
      break;
    case HighLatitudeChoice.twilightAngle:
      params.highLatitudeRule = HighLatitudeRule.twilightAngle;
      break;
  }
  // Polar day/night: use the nearest latitude where the sun rises and sets.
  params.polarCircleResolution = PolarCircleResolution.aqrabBalad;
  for (final entry in settings.minuteAdjustments.entries) {
    params.adjustments[entry.key] = entry.value;
  }
  // Only the y/m/d fields are used by the library; UTC keeps this independent
  // of the host's timezone.
  final times = PrayerTimes(
    coordinates: coordinates,
    date: DateTime.utc(year, month, day),
    calculationParameters: params,
    precision: true,
  );
  tz.TZDateTime at(DateTime utc) => tz.TZDateTime.from(utc.toUtc(), location);
  var ishaUtc = times.isha;
  if (ummAlQuraRamadanIshaApplies(
      settings.method, HijriDate.fromGregorian(DateTime(year, month, day)).month)) {
    ishaUtc = times.maghrib.toUtc().add(Duration(
        minutes: ummAlQuraRamadanIshaMinutes +
            (settings.minuteAdjustments[Prayer.isha] ?? 0)));
  }
  return DayTimes(
    fajr: at(times.fajr),
    sunrise: at(times.sunrise),
    dhuhr: at(times.dhuhr),
    asr: at(times.asr),
    maghrib: at(times.maghrib),
    isha: at(ishaUtc),
    location: location,
  );
}

/// Great-circle distance to the Kaaba in km (haversine).
double kaabaDistanceKm(double latitude, double longitude) {
  const kLat = 21.422487, kLon = 39.826206;
  const r = 6371.0088;
  final p1 = latitude * 3.141592653589793 / 180;
  final p2 = kLat * 3.141592653589793 / 180;
  final dp = p2 - p1;
  final dl = (kLon - longitude) * 3.141592653589793 / 180;
  final a = _sin(dp / 2) * _sin(dp / 2) + _cos(p1) * _cos(p2) * _sin(dl / 2) * _sin(dl / 2);
  return 2 * r * _atan2(_sqrt(a), _sqrt(1 - a));
}

double _sin(double v) => math.sin(v);
double _cos(double v) => math.cos(v);
double _atan2(double y, double x) => math.atan2(y, x);
double _sqrt(double v) => math.sqrt(v);
