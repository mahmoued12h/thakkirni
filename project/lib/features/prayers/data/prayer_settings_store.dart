// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:adhan_dart/adhan_dart.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/prayer_method.dart';

const _methodKey = 'prayer_method_v1';
const _highLatKey = 'prayer_high_latitude_v1';
const _adjKey = 'prayer_adjust_';

/// In-memory copy of the user's calculation choices so synchronous code (the
/// alarm scheduler) can read them. Call [load] before calculating.
class PrayerSettingsStore {
  /// null means automatic: the method suggested for the country of the place.
  static PrayerMethod? method;
  static HighLatitudeChoice highLatitude = HighLatitudeChoice.automatic;
  static final Map<Prayer, int> adjustments = {};

  static const adjustable = [Prayer.fajr, Prayer.sunrise, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha];

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    method = PrayerMethod.byName(prefs.getString(_methodKey));
    highLatitude = HighLatitudeChoice.byName(prefs.getString(_highLatKey)) ?? HighLatitudeChoice.automatic;
    adjustments.clear();
    for (final p in adjustable) {
      final v = prefs.getInt('$_adjKey${p.name}');
      if (v != null && v != 0) adjustments[p] = v;
    }
  }

  static Future<void> setMethod(PrayerMethod? value) async {
    method = value;
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_methodKey);
    } else {
      await prefs.setString(_methodKey, value.name);
    }
  }

  static Future<void> setHighLatitude(HighLatitudeChoice value) async {
    highLatitude = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_highLatKey, value.name);
  }

  static Future<void> setAdjustment(Prayer prayer, int minutes) async {
    final clamped = minutes.clamp(-30, 30);
    if (clamped == 0) {
      adjustments.remove(prayer);
    } else {
      adjustments[prayer] = clamped;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_adjKey${prayer.name}', clamped);
  }
}
