// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/fajr_alarm_settings.dart';

/// Stores the plain Fajr alarm settings next to the other prayer preferences.
class FajrAlarmSettingsStore {
  static const String _enabledKey = 'fajr_alarm_enabled';
  static const String _minutesBeforeKey = 'fajr_alarm_minutes_before';
  static const String _soundKey = 'fajr_alarm_sound';
  static const String _vibrateKey = 'fajr_alarm_vibrate';
  static const String _snoozeKey = 'fajr_alarm_snooze_minutes';

  Future<FajrAlarmSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawSound = prefs.getString(_soundKey);
    return FajrAlarmSettings(
      enabled: prefs.getBool(_enabledKey) ?? false,
      minutesBefore:
          prefs.getInt(_minutesBeforeKey) ??
          const FajrAlarmSettings().minutesBefore,
      sound: rawSound == 'adhan'
          ? FajrAlarmSound.adhan
          : FajrAlarmSound.system,
      vibrate: prefs.getBool(_vibrateKey) ?? true,
      snoozeMinutes:
          prefs.getInt(_snoozeKey) ??
          const FajrAlarmSettings().snoozeMinutes,
    );
  }

  Future<void> save(FajrAlarmSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, settings.enabled);
    await prefs.setInt(_minutesBeforeKey, settings.minutesBefore);
    await prefs.setString(
      _soundKey,
      settings.sound == FajrAlarmSound.adhan ? 'adhan' : 'system',
    );
    await prefs.setBool(_vibrateKey, settings.vibrate);
    await prefs.setInt(_snoozeKey, settings.snoozeMinutes);
  }
}
