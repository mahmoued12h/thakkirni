// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

const _kNudgeKey = 'companion_nudge_on';
const _kEveningKey = 'companion_evening_on';
const _kNudgeId = 46101;
const _kEveningId = 46102;

/// Two optional daily reminders for the companion. Both are off by default and
/// only ever scheduled on this device; nothing leaves the phone.
class CompanionReminder {
  Future<bool> isOn({required bool evening}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(evening ? _kEveningKey : _kNudgeKey) ?? false;
  }

  Future<void> set({required bool evening, required bool on}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(evening ? _kEveningKey : _kNudgeKey, on);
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
    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_stat_thakkirni'),
      ),
    );
    await plugin.cancel(_kNudgeId);
    await plugin.cancel(_kEveningId);

    final nudge = await isOn(evening: false);
    final evening = await isOn(evening: true);
    if (!nudge && !evening) return;

    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    var mode = AndroidScheduleMode.inexactAllowWhileIdle;
    try {
      if (await android?.canScheduleExactNotifications() ?? false) {
        mode = AndroidScheduleMode.exactAllowWhileIdle;
      }
    } catch (_) {}

    if (nudge) {
      await _schedule(
        plugin,
        id: _kNudgeId,
        hour: 20,
        minute: 0,
        title: 'رفيقك الروحي',
        body: 'كيف حال قلبك اليوم؟ مساحة هادئة إن أردت.',
        mode: mode,
      );
    }
    if (evening) {
      await _schedule(
        plugin,
        id: _kEveningId,
        hour: 21,
        minute: 30,
        title: 'سؤال المساء',
        body: 'قبل النوم: ما الذي تشكر الله عليه اليوم؟',
        mode: mode,
      );
    }
  }

  Future<void> _schedule(
    FlutterLocalNotificationsPlugin plugin, {
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required AndroidScheduleMode mode,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await plugin.zonedSchedule(
      id,
      title,
      body,
      at,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'thakkirni_companion_reminder',
          'تذكير الرفيق الروحي',
          channelDescription: 'تذكير يومي اختياري من الرفيق الروحي',
        ),
      ),
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}
