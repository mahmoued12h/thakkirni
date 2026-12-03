// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../calendar/domain/hijri_date.dart';

/// Optional Monday, Thursday and estimated white-day reminders.
class FastingReminderService {
  FastingReminderService({FlutterLocalNotificationsPlugin? notifications})
    : _notifications = notifications ?? FlutterLocalNotificationsPlugin();

  static const _mondayThursdayKey = 'fasting_monday_thursday_enabled';
  static const _whiteDaysKey = 'fasting_white_days_enabled';
  static const _occasionsKey = 'fasting_occasions_enabled';
  static const _occasionIdBase = 45500;
  static const _noteKey = 'fasting_last_scheduled_note';
  static const _idMonday = 45201;
  static const _idThursday = 45202;
  static const _whiteDayIdBase = 45300;
  final FlutterLocalNotificationsPlugin _notifications;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_stat_thakkirni'),
      iOS: DarwinInitializationSettings(),
    );
    await _notifications.initialize(settings);
    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
    _initialized = true;
  }

  Future<bool> mondayThursdayEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_mondayThursdayKey) ??
      false;
  Future<bool> whiteDaysEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_whiteDaysKey) ?? false;

  Future<bool> occasionsEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_occasionsKey) ?? false;

  Future<void> setOccasionsEnabled(bool value) async {
    await (await SharedPreferences.getInstance()).setBool(_occasionsKey, value);
    await reschedule();
  }

  Future<void> setMondayThursdayEnabled(bool value) async {
    await (await SharedPreferences.getInstance()).setBool(
      _mondayThursdayKey,
      value,
    );
    await reschedule();
  }

  Future<void> setWhiteDaysEnabled(bool value) async {
    await (await SharedPreferences.getInstance()).setBool(_whiteDaysKey, value);
    await reschedule();
  }

  Future<void> reschedule({DateTime? now}) async {
    await initialize();
    final weekly = await mondayThursdayEnabled();
    final white = await whiteDaysEnabled();
    final occasions = await occasionsEnabled();
    for (var i = 0; i < 8; i++) {
      await _notifications.cancel(_occasionIdBase + i);
    }
    await _notifications.cancel(_idMonday);
    await _notifications.cancel(_idThursday);
    for (var i = 0; i < 65; i++) {
      await _notifications.cancel(_whiteDayIdBase + i);
    }
    if (!weekly && !white && !occasions) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'thakkirni_fasting_reminders',
        'تذكيرات الصيام',
        channelDescription: 'تذكيرات اختيارية قبل أيام الصيام',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
    );
    final current = now ?? DateTime.now();
    final mode = await _scheduleMode();
    if (weekly) {
      final sunday = _nextReminder(current, DateTime.sunday);
      final wednesday = _nextReminder(current, DateTime.wednesday);
      await _notifications.zonedSchedule(
        _idMonday,
        'تذكير بصيام يوم الاثنين',
        'غدًا يوم الاثنين؛ إن كنت تنوي الصيام فاستعد له.',
        tz.TZDateTime.from(sunday, tz.local),
        details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: 'fasting_monday',
      );
      await _notifications.zonedSchedule(
        _idThursday,
        'تذكير بصيام يوم الخميس',
        'غدًا يوم الخميس؛ إن كنت تنوي الصيام فاستعد له.',
        tz.TZDateTime.from(wednesday, tz.local),
        details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: 'fasting_thursday',
      );
    }
    if (white) {
      final dates = upcomingWhiteDayReminders(current, horizonDays: 65);
      for (var i = 0; i < dates.length; i++) {
        final item = dates[i];
        await _notifications.zonedSchedule(
          _whiteDayIdBase + i,
          'تذكير بالأيام البيض',
          'غدًا موعد اليوم الأبيض ' +
              item.hijriDay.toString() +
              ' من الشهر الهجري (بحسب التقويم الحسابي التقريبي).',
          tz.TZDateTime.from(item.reminderAt, tz.local),
          details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: 'fasting_white_day',
        );
      }
    }
    if (occasions) {
      final items = upcomingOccasionReminders(current);
      for (var i = 0; i < items.length && i < 8; i++) {
        final item = items[i];
        await _notifications.zonedSchedule(
          _occasionIdBase + i,
          item.title,
          item.body,
          tz.TZDateTime.from(item.reminderAt, tz.local),
          details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: 'fasting_occasion',
        );
      }
    }
    final stamp = current
        .toIso8601String()
        .substring(0, 16)
        .replaceFirst('T', ' ');
    await (await SharedPreferences.getInstance()).setString(
      _noteKey,
      'آخر جدولة: $stamp'
      '${weekly ? ' · الاثنين: الأحد 8 م · الخميس: الأربعاء 8 م' : ''}'
      '${white ? ' · أيام بيض مجدولة: ${upcomingWhiteDayReminders(current).length}' : ''}'
      '${mode == AndroidScheduleMode.exactAllowWhileIdle ? '' : ' · تنبيه غير دقيق (الإنذار الدقيق غير مسموح)'}',
    );
  }

  /// Exact alarms when allowed; otherwise an inexact alarm that is still
  /// delivered while the phone is idle, so scheduling never throws and a
  /// reminder is never silently lost.
  Future<AndroidScheduleMode> _scheduleMode() async {
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return AndroidScheduleMode.exactAllowWhileIdle;
    try {
      final ok = await android.canScheduleExactNotifications();
      return ok == false
          ? AndroidScheduleMode.inexactAllowWhileIdle
          : AndroidScheduleMode.exactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  /// Re-arms the reminders on app start when either one is on (white-day
  /// alarms are one-off and only cover about two months). Never asks for
  /// permission when both are off.
  Future<void> refreshIfEnabled() async {
    if (await mondayThursdayEnabled() ||
        await whiteDaysEnabled() ||
        await occasionsEnabled()) {
      await reschedule();
    }
  }

  /// Human-readable note about the last scheduling, kept on the device so a
  /// missed reminder can be explained.
  Future<String?> lastScheduledNote() async =>
      (await SharedPreferences.getInstance()).getString(_noteKey);

  static DateTime _nextReminder(DateTime now, int weekday) {
    var days = (weekday - now.weekday) % 7;
    var result = DateTime(now.year, now.month, now.day + days, 20);
    if (!result.isAfter(now)) result = result.add(const Duration(days: 7));
    return result;
  }

  /// Evening-before reminders for the day of Arafah (9 Dhul Hijjah) and
  /// Ashura (10 Muharram) on the approximate calculated calendar, over the next
  /// year. No rulings or rewards are attached.
  static List<OccasionReminder> upcomingOccasionReminders(DateTime now) {
    final result = <OccasionReminder>[];
    for (var offset = 1; offset <= 400; offset++) {
      final date = DateTime(now.year, now.month, now.day + offset);
      final h = HijriDate.fromGregorian(date);
      final isArafah = h.month == 12 && h.day == 9;
      final isAshura = h.month == 1 && h.day == 10;
      if (!isArafah && !isAshura) continue;
      final reminder = DateTime(date.year, date.month, date.day - 1, 20);
      if (!reminder.isAfter(now)) continue;
      result.add(OccasionReminder(
        reminderAt: reminder,
        title: isArafah ? 'غدًا يوم عرفة' : 'غدًا يوم عاشوراء',
        body: (isArafah ? 'يوم عرفة' : 'يوم عاشوراء') +
            ' غدًا بحسب التقويم الحسابي التقريبي؛ إن كنت تنوي الصيام فاستعد له.',
      ));
    }
    return result;
  }

  static List<WhiteDayReminder> upcomingWhiteDayReminders(
    DateTime now, {
    int horizonDays = 65,
  }) {
    final result = <WhiteDayReminder>[];
    for (var offset = 1; offset <= horizonDays; offset++) {
      final date = DateTime(now.year, now.month, now.day + offset);
      final hijri = HijriDate.fromGregorian(date);
      if (hijri.day < 13 || hijri.day > 15) continue;
      final reminder = DateTime(date.year, date.month, date.day - 1, 20);
      if (reminder.isAfter(now)) {
        result.add(
          WhiteDayReminder(
            fastingDate: date,
            reminderAt: reminder,
            hijriDay: hijri.day,
          ),
        );
      }
    }
    return result;
  }
}

class WhiteDayReminder {
  const WhiteDayReminder({
    required this.fastingDate,
    required this.reminderAt,
    required this.hijriDay,
  });
  final DateTime fastingDate;
  final DateTime reminderAt;
  final int hijriDay;
}

class OccasionReminder {
  const OccasionReminder({
    required this.reminderAt,
    required this.title,
    required this.body,
  });
  final DateTime reminderAt;
  final String title;
  final String body;
}
