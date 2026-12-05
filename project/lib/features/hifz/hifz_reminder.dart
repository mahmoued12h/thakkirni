// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

const _kOnKey = 'hifz_reminder_on';
const _kHourKey = 'hifz_reminder_hour';
const _kMinuteKey = 'hifz_reminder_minute';
const _kNotificationId = 46001;

/// One optional daily review reminder. Off by default.
class HifzReminder {
  Future<bool> isOn() async =>
      (await SharedPreferences.getInstance()).getBool(_kOnKey) ?? false;

  Future<(int, int)> time() async {
    final p = await SharedPreferences.getInstance();
    return (p.getInt(_kHourKey) ?? 20, p.getInt(_kMinuteKey) ?? 0);
  }

  Future<void> set({required bool on, int? hour, int? minute}) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kOnKey, on);
    if (hour != null) await p.setInt(_kHourKey, hour);
    if (minute != null) await p.setInt(_kMinuteKey, minute);
    await apply();
  }

  Future<void> apply() async {
    final plugin = FlutterLocalNotificationsPlugin();
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }
    await plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_stat_thakkirni'),
    ));
    await plugin.cancel(_kNotificationId);
    if (!await isOn()) return;
    final android = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    var mode = AndroidScheduleMode.inexactAllowWhileIdle;
    try {
      if (await android?.canScheduleExactNotifications() ?? false) {
        mode = AndroidScheduleMode.exactAllowWhileIdle;
      }
    } catch (_) {}
    final (h, m) = await time();
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await plugin.zonedSchedule(
      _kNotificationId,
      'وقت مراجعة المحفوظ',
      'افتح «حفظ القرآن» وراجع ما حان موعد مراجعته.',
      at,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'thakkirni_hifz_reminder',
          'تذكير مراجعة الحفظ',
          channelDescription: 'تذكير يومي اختياري لمراجعة المحفوظ',
        ),
      ),
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}
