import 'dart:io';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/prayer_schedule.dart';
import 'location_service.dart';
import 'prayer_calculation_service.dart';

/// A bundled adhan recording shipped with the app. Every bundled recording
/// is CC BY-SA 4.0 licensed; attribution lives in assets/audio/ATTRIBUTION.md
/// and must stay with the app.
class AdhanBundledSound {
  const AdhanBundledSound({
    required this.id,
    required this.assetPath,
    required this.titleAr,
    required this.titleEn,
  });

  final String id;
  final String assetPath;
  final String titleAr;
  final String titleEn;
}

/// Schedules prayer-time notifications and the optional 15-minute reminder.
/// The same imported adhan recording is used for all five prayers.
///
/// Platform note: local-notification sound playback is controlled by the OS.
/// iOS limits custom notification sounds to short clips (up to 30 seconds).
/// A full-length adhan while the app is terminated needs a native alarm/audio
/// implementation and cannot be guaranteed by Flutter local notifications.
class AdhanAudioService {
  AdhanAudioService({
    FlutterLocalNotificationsPlugin? notifications,
    AudioPlayer? player,
  })  : _notifications = notifications ?? FlutterLocalNotificationsPlugin(),
        _player = player ?? AudioPlayer();

  static const int _idBase = 42000;
  static const int _daysToSchedule = 6; // 60 notifications, below iOS's 64 cap. Rescheduled on every app start.
  static const int _prayerCount = 5;
  static const String _adhanPathKey = 'adhan_audio_path';
  static const String _reminderEnabledKey = 'prayer_reminder_enabled';

  final FlutterLocalNotificationsPlugin _notifications;
  final AudioPlayer _player;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      final zoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zoneName));
    } catch (_) {
      // The device's local offset is used as a safe fallback for this session.
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: false,
        requestSoundPermission: true,
      ),
    );

    await _notifications.initialize(initializationSettings);
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
    await _notifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, sound: true);

    _initialized = true;
  }

  Future<bool> isPrayerEnabled(PrayerName prayer) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prayerKey(prayer)) ?? true;
  }

  Future<void> setPrayerEnabled(PrayerName prayer, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prayerKey(prayer), enabled);
  }

  Future<bool> isReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_reminderEnabledKey) ?? true;
  }

  Future<void> setReminderEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reminderEnabledKey, enabled);
  }

  /// Bundled recordings the user can pick without importing anything.
  static const List<AdhanBundledSound> bundledSounds = [
    AdhanBundledSound(
      id: 'azan_andrewler',
      assetPath: 'assets/audio/adhan_azan_andrewler.ogg',
      titleAr: 'أذان (تسجيل Andrewler)',
      titleEn: 'Adhan by Andrewler, CC BY-SA 4.0, Wikimedia Commons',
    ),
    AdhanBundledSound(
      id: 'aaqib_azeez',
      assetPath: 'assets/audio/adhan_aaqib_azeez.mp3',
      titleAr: 'الأذان - عاقب عزيز',
      titleEn: 'The Adhan by Aaqib Azeez, CC BY-SA 4.0, Wikimedia Commons',
    ),
  ];

  static const String _assetPrefix = 'asset:';

  Future<String?> getAdhanFilePath() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_adhanPathKey);
    if (path == null || path.startsWith(_assetPrefix)) return path;
    if (!await File(path).exists()) return null;
    return path;
  }

  /// The currently selected adhan source: an `asset:`-prefixed bundled
  /// recording, or a file path imported by the user. Null when nothing is
  /// selected or the imported file was deleted.
  Future<String?> getSelectedAdhanSource() => getAdhanFilePath();

  /// Selects one of [bundledSounds] as the adhan recording.
  Future<void> selectBundledAdhan(String soundId) async {
    final sound = bundledSounds.cast<AdhanBundledSound?>().firstWhere(
          (s) => s?.id == soundId,
          orElse: () => null,
        );
    if (sound == null) {
      throw ArgumentError('Unknown bundled adhan sound: $soundId');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_adhanPathKey, '$_assetPrefix${sound.assetPath}');
  }

  /// Imports one recording to app-private storage; it is shared by all prayers.
  Future<String?> importAdhanRecording() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['mp3', 'wav', 'm4a'],
      allowMultiple: false,
      withData: false,
    );
    final sourcePath = result?.files.single.path;
    if (sourcePath == null) return null;

    final directory = await getApplicationDocumentsDirectory();
    final adhanDirectory = Directory(p.join(directory.path, 'adhan_audio'));
    await adhanDirectory.create(recursive: true);
    final extension = p.extension(sourcePath).toLowerCase();
    final destination = p.join(adhanDirectory.path, 'adhan$extension');
    final copied = await File(sourcePath).copy(destination);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_adhanPathKey, copied.path);
    return copied.path;
  }

  Future<void> previewAdhan() async {
    final source = await getAdhanFilePath();
    if (source == null) {
      throw StateError('لم يتم اختيار تسجيل الأذان بعد.');
    }
    await _player.stop();
    if (source.startsWith(_assetPrefix)) {
      await _player.setAsset(source.substring(_assetPrefix.length));
    } else {
      await _player.setFilePath(source);
    }
    await _player.play();
  }

  Future<void> stopPreview() => _player.stop();

  /// Rebuilds the next three days of prayer notifications.
  /// Each prayer has an entry-time notification; optional reminders are 15 min
  /// earlier. Sunrise is deliberately excluded because it is not a prayer.
  Future<void> reschedulePrayerNotifications({
    required DeviceCoordinates coordinates,
    required Madhab madhab,
    required PrayerCalculationService calculationService,
  }) async {
    await initialize();
    final reminderEnabled = await isReminderEnabled();

    for (var dayOffset = 0; dayOffset < _daysToSchedule; dayOffset++) {
      for (var prayerIndex = 0; prayerIndex < _prayerCount; prayerIndex++) {
        final id = _idBase + dayOffset * 10 + prayerIndex * 2;
        await _notifications.cancel(id);
        await _notifications.cancel(id + 1);
      }
    }

    for (var dayOffset = 0; dayOffset < _daysToSchedule; dayOffset++) {
      final date = DateTime.now().add(Duration(days: dayOffset));
      final schedule = calculationService.calculate(
        coordinates: coordinates,
        date: DateTime(date.year, date.month, date.day),
        madhab: madhab,
      );

      for (var prayerIndex = 0; prayerIndex < _prayerCount; prayerIndex++) {
        final prayer = _prayers[prayerIndex];
        if (!await isPrayerEnabled(prayer)) continue;
        final event = schedule.events.firstWhere((item) => item.name == prayer);
        final id = _idBase + dayOffset * 10 + prayerIndex * 2;
        final prayerTime = tz.TZDateTime.from(event.time, tz.local);
        if (prayerTime.isAfter(tz.TZDateTime.now(tz.local))) {
          await _schedule(
            id: id,
            title: 'حان الآن وقت صلاة ${event.arabicName}',
            body: 'حيَّ على الصلاة، واجعل الصلاة في وقتها من أجمل عادات يومك.',
            at: prayerTime,
            payload: 'adhan:${prayer.name}',
          );
        }

        final reminderTime = prayerTime.subtract(const Duration(minutes: 15));
        if (reminderEnabled &&
            reminderTime.isAfter(tz.TZDateTime.now(tz.local))) {
          await _schedule(
            id: id + 1,
            title: 'اقترب موعد صلاة ${event.arabicName}',
            body: 'تهيأ للصلاة، فالصلاة على وقتها من أحب الأعمال إلى الله.',
            at: reminderTime,
            payload: 'reminder:${prayer.name}',
          );
        }
      }
    }
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime at,
    required String payload,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'thakkirni_prayer_times',
        'مواقيت الصلاة',
        channelDescription: 'تنبيهات دخول أوقات الصلوات والتذكير قبلها',
        importance: Importance.max,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: false,
        presentSound: true,
      ),
    );

    // Android 13+/14 can deny exact alarms. Fall back to an inexact (but still
    // delivered while idle) alarm instead of failing and losing the alert.
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    var canExact = true;
    if (androidPlugin != null) {
      try {
        canExact = (await androidPlugin.canScheduleExactNotifications()) ?? true;
      } catch (_) {
        canExact = false;
      }
    }

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      at,
      details,
      androidScheduleMode: canExact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  String _prayerKey(PrayerName prayer) => 'adhan_enabled_${prayer.name}';

  static const List<PrayerName> _prayers = [
    PrayerName.fajr,
    PrayerName.dhuhr,
    PrayerName.asr,
    PrayerName.maghrib,
    PrayerName.isha,
  ];

  Future<void> dispose() async {
    await _player.dispose();
  }
}
