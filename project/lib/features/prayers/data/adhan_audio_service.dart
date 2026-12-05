// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';
import 'dart:io';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../domain/fajr_alarm_settings.dart';
import '../domain/prayer_schedule.dart';
import 'fajr_alarm_settings_store.dart';
import 'location_service.dart';
import 'prayer_calculation_service.dart';

/// A bundled adhan recording shipped with the app. Licenses are CC BY-SA 4.0
/// or CC0; attribution lives in assets/audio/ATTRIBUTION.md and must stay with
/// the app. Recordings are used unmodified.
class AdhanBundledSound {
  const AdhanBundledSound({
    required this.id,
    required this.assetPath,
    required this.rawResource,
    required this.titleAr,
    required this.titleEn,
    required this.license,
    this.shortNameAr,
    this.durationAr,
  });

  final String id;
  final String assetPath;

  /// Android res/raw name (no extension) used as the notification sound.
  final String rawResource;
  final String titleAr;
  final String titleEn;
  final String license;

  /// Short display name for the picker; the long title stays for credits.
  final String? shortNameAr;
  final String? durationAr;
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
  }) : _notifications = notifications ?? FlutterLocalNotificationsPlugin(),
       _player = player ?? AudioPlayer();

  static const int _idBase = 42000;
  // 14 days ahead on Android so the adhan keeps coming even if the app is not
  // opened for two weeks. The batch is rebuilt on every app start and the
  // plugin's boot receiver restores it after a reboot.
  static const int _daysToSchedule = 14;
  // Rolling window of precomputed times handed to the native alarm engine.
  static const int _nativeDays = 30;
  static const String _nativePlanKey = 'adhan_native_plan_v1';
  static const MethodChannel _native = MethodChannel('thakkirni/adhan_native');
  bool _nativeOk = false;
  static const int _prayerCount = 5;
  static const String _adhanPathKey = 'adhan_audio_path';
  static const String _defaultSoundId = 'adhan_cc0_beautiful';
  static const String _reminderEnabledKey = 'prayer_reminder_enabled';
  static const String _silentKey = 'adhan_silent_alerts';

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
      android: AndroidInitializationSettings('@drawable/ic_stat_thakkirni'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: false,
        requestSoundPermission: true,
      ),
    );

    await _notifications.initialize(initializationSettings);
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
    await _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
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

  /// When true, the prayer-time notification appears without any adhan sound.
  Future<bool> isSilentAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_silentKey) ?? false;
  }

  Future<void> setSilentAlerts(bool silent) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_silentKey, silent);
  }

  /// True while the in-app preview is playing; false when stopped or finished.
  Stream<bool> get previewPlaying => _player.playerStateStream
      .map(
        (state) =>
            state.playing && state.processingState != ProcessingState.completed,
      )
      .distinct();

  /// Stops the in-app preview and dismisses any adhan notification that is
  /// showing, which also stops its sound.
  Future<void> stopAdhanNow() async {
    await _player.stop();
    try {
      await _native.invokeMethod('stop');
    } catch (_) {}
    try {
      final active = await _notifications.getActiveNotifications();
      for (final item in active) {
        final id = item.id;
        if (id != null && id >= _idBase && id < _idBase + 1000) {
          await _notifications.cancel(id);
        }
      }
    } catch (_) {
      // Listing active notifications is best effort.
    }
  }

  /// Bundled recordings the user can pick without importing anything.
  static const List<AdhanBundledSound> bundledSounds = [
    AdhanBundledSound(
      id: 'azan_andrewler',
      assetPath: 'assets/audio/adhan_azan_andrewler.ogg',
      rawResource: 'adhan_andrewler',
      titleAr: 'أذان (تسجيل Andrewler)',
      titleEn: 'Adhan by Andrewler, Wikimedia Commons',
      shortNameAr: 'أذان (Andrewler)',
      license: 'CC BY-SA 4.0',
    ),
    AdhanBundledSound(
      id: 'aaqib_azeez',
      assetPath: 'assets/audio/adhan_aaqib_azeez.mp3',
      rawResource: 'adhan_aaqib',
      titleAr: 'الأذان - عاقب عزيز',
      titleEn: 'The Adhan by Aaqib Azeez, Wikimedia Commons',
      shortNameAr: 'أذان عاقب عزيز',
      license: 'CC BY-SA 4.0',
    ),
    AdhanBundledSound(
      id: 'adhan_cc0_beautiful',
      assetPath: 'assets/audio/adhan_cc0_beautiful_adam_synagda.ogg',
      rawResource: 'adhan_cc0_beautiful',
      titleAr: 'أذان كامل (حوالي ٢٫٥ دقيقة)',
      titleEn: 'Beautiful adhan by Adam-synagda, Wikimedia Commons',
      shortNameAr: 'أذان كامل',
      durationAr: '٢٫٥ د',
      license: 'CC0',
    ),
    AdhanBundledSound(
      id: 'adhan_cc0_aishatu98',
      assetPath: 'assets/audio/adhan_cc0_aishatu98.ogg',
      rawResource: 'adhan_cc0_aishatu',
      titleAr: 'أذان هادئ، مقطع قصير (٤٢ ثانية)',
      titleEn: 'Adhan by Aishatu98, Wikimedia Commons',
      shortNameAr: 'أذان هادئ (مقطع قصير)',
      durationAr: '٤٢ ث',
      license: 'CC0',
    ),
    AdhanBundledSound(
      id: 'adhan_medina_ejaz215',
      assetPath: 'assets/audio/adhan_medina_ejaz215.ogg',
      rawResource: 'adhan_medina_ejaz',
      titleAr: 'أذان المسجد النبوي (كامل، حوالي ٣ دقائق)',
      titleEn: 'Call to prayer from the Prophet\'s Mosque by ejaz215 (full recording, about 3 min), Wikimedia Commons',
      shortNameAr: 'أذان المسجد النبوي',
      durationAr: '٣ د',
      license: 'CC BY 3.0',
    ),
    AdhanBundledSound(
      id: 'adhan_madeenah_azzan',
      assetPath: 'assets/audio/adhan_madeenah_azzan.ogg',
      rawResource: 'adhan_madeenah_azzan',
      titleAr: 'أذان المدينة، مقطع قصير (٣٠ ثانية)',
      titleEn: 'Al-Azzan, Madeenah evening liturgy (30 s), Wikimedia Commons, public domain as stated there',
      shortNameAr: 'أذان المدينة (مقطع قصير)',
      durationAr: '٣٠ ث',
      license: 'Public domain (as stated on Commons)',
    ),
  ];

  static const String _assetPrefix = 'asset:';

  Future<String?> getAdhanFilePath() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(_adhanPathKey);
    // Nothing chosen yet: use a full-length adhan (about 2.5 minutes), never a
    // short excerpt.
    if (path == null) {
      return '$_assetPrefix${bundledSounds.firstWhere((x) => x.id == _defaultSoundId).assetPath}';
    }
    if (path.startsWith(_assetPrefix)) return path;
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
    if (_player.playing &&
        _player.processingState != ProcessingState.completed) {
      await _player.stop();
      return;
    }
    if (source.startsWith(_assetPrefix)) {
      await _player.setAsset(source.substring(_assetPrefix.length));
    } else {
      await _player.setFilePath(source);
    }
    await _player.play();
  }

  /// Schedules the real adhan notification (same channel and sound as prayer
  /// time) a few seconds from now, so the user can check sound, stop button and
  /// permissions without waiting for a prayer.
  Future<void> scheduleTestAdhan({int seconds = 10}) async {
    await initialize();
    if (Platform.isAndroid && await _armNativeTest(seconds)) return;
    await _schedule(
      id: _idBase + 900,
      title: 'تجربة الأذان',
      body: 'هذا اختبار لصوت الأذان المختار. اضغط "إيقاف الأذان" لإيقافه.',
      at: tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds)),
      payload: 'adhan:test',
    );
  }

  /// Rings the plain Fajr alarm a few seconds from now so the user can check
  /// its sound, vibration, stop and snooze without waiting for Fajr.
  Future<bool> scheduleFajrAlarmTest({int seconds = 60}) async {
    await initialize();
    if (!Platform.isAndroid) return false;
    try {
      await _refreshNativeAlarmFields();
      await _native.invokeMethod('alarmTest', {'seconds': seconds});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Stops a ringing Fajr alarm immediately.
  Future<void> stopFajrAlarm() async {
    if (!Platform.isAndroid) return;
    try {
      await _native.invokeMethod('alarmStop');
    } catch (_) {}
  }

  /// The alarm settings live inside the same native plan; refresh its alarm
  /// fields so a test ring uses the current sound and vibration choice.
  Future<void> _refreshNativeAlarmFields() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_nativePlanKey);
    if (raw == null) return;
    final Map<String, dynamic> plan = Map<String, dynamic>.from(
      jsonDecode(raw) as Map,
    );
    final alarm = await FajrAlarmSettingsStore().load();
    plan.addAll(alarm.toNativePlan());
    if (alarm.sound == FajrAlarmSound.adhan) {
      plan['sound'] = await _nativeSoundName();
    }
    await prefs.setString(_nativePlanKey, jsonEncode(plan));
  }

  /// (notifications allowed, exact alarms allowed). Null means unknown.
  Future<(bool?, bool?)> permissionStatus() async {
    await initialize();
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return (null, null);
    bool? enabled;
    bool? exact;
    try {
      enabled = await android.areNotificationsEnabled();
    } catch (_) {}
    try {
      exact = await android.canScheduleExactNotifications();
    } catch (_) {}
    return (enabled, exact);
  }

  Future<void> requestPermissions() async {
    await initialize();
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  /// Pending adhan alerts the system still holds: how many, and the first few
  /// titles in schedule order. Used by the in-app diagnostic.
  Future<(int, List<String>)> pendingAdhanSummary() async {
    await initialize();
    final pending = await _notifications.pendingNotificationRequests();
    final adhan =
        pending
            .where(
              (r) =>
                  r.id >= _idBase &&
                  r.id < _idBase + 1000 &&
                  (r.payload ?? '').startsWith('adhan:'),
            )
            .toList()
          ..sort((a, b) => a.id.compareTo(b.id));
    return (adhan.length, adhan.take(3).map((r) => r.title ?? '').toList());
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
    final alarm = await FajrAlarmSettingsStore().load();

    for (var dayOffset = 0; dayOffset < _daysToSchedule; dayOffset++) {
      for (var prayerIndex = 0; prayerIndex < _prayerCount; prayerIndex++) {
        final id = _idBase + dayOffset * 10 + prayerIndex * 2;
        await _notifications.cancel(id);
        await _notifications.cancel(id + 1);
      }
    }

    await _writeNativePlan(
      coordinates: coordinates,
      madhab: madhab,
      calculationService: calculationService,
    );

    for (var dayOffset = 0; dayOffset < _daysToSchedule; dayOffset++) {
      final schedule = calculationService.calculate(
        coordinates: coordinates,
        dayOffset: dayOffset,
        madhab: madhab,
      );

      for (var prayerIndex = 0; prayerIndex < _prayerCount; prayerIndex++) {
        final prayer = _prayers[prayerIndex];
        if (!await isPrayerEnabled(prayer)) continue;
        final event = schedule.events.firstWhere((item) => item.name == prayer);
        final id = _idBase + dayOffset * 10 + prayerIndex * 2;
        final prayerTime = tz.TZDateTime.from(event.time, tz.local);
        // At zero minutes the plain Fajr alarm rings at the adhan itself, so
        // that notification stays text-only and silent.
        final replacedByAlarm =
            prayer == PrayerName.fajr && alarm.replacesFajrAdhan;
        if (prayerTime.isAfter(tz.TZDateTime.now(tz.local))) {
          await _schedule(
            id: id,
            title: 'حان الآن وقت صلاة ${event.arabicName}',
            body: 'حيَّ على الصلاة، واجعل الصلاة في وقتها من أجمل عادات يومك.',
            at: prayerTime,
            payload: 'adhan:${prayer.name}',
            silentOverride: replacedByAlarm,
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

  /// Saves the next [_nativeDays] days of enabled prayer times for the native
  /// alarm engine and arms its next alarm. Offline: pure calculation.
  Future<void> _writeNativePlan({
    required DeviceCoordinates coordinates,
    required Madhab madhab,
    required PrayerCalculationService calculationService,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final times = <Map<String, Object>>[];
      final now = DateTime.now();
      final alarm = await FajrAlarmSettingsStore().load();
      for (var dayOffset = 0; dayOffset < _nativeDays; dayOffset++) {
        final schedule = calculationService.calculate(
          coordinates: coordinates,
          dayOffset: dayOffset,
          madhab: madhab,
        );
        for (final prayer in _prayers) {
          if (!await isPrayerEnabled(prayer)) continue;
          final event = schedule.events.firstWhere(
            (item) => item.name == prayer,
          );
          // At zero minutes the plain alarm rings at the adhan itself, so it
          // takes the Fajr slot instead of playing over it.
          if (prayer == PrayerName.fajr && alarm.replacesFajrAdhan) continue;
          if (!event.time.isAfter(now)) continue;
          times.add({
            't': event.time.millisecondsSinceEpoch,
            'p': prayer.name,
            'ar': event.arabicName,
          });
        }
        final fajrEvent = schedule.events.firstWhere(
          (item) => item.name == PrayerName.fajr,
        );
        times.addAll(
          fajrAlarmPlanEntries(
            fajr: fajrEvent.time,
            settings: alarm,
            now: now,
          ),
        );
      }
      final source = await getAdhanFilePath();
      String sound = '';
      if (source != null) {
        if (source.startsWith(_assetPrefix)) {
          final asset = source.substring(_assetPrefix.length);
          for (final item in bundledSounds) {
            if (item.assetPath == asset) sound = item.rawResource;
          }
        } else {
          sound = 'file:$source';
        }
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _nativePlanKey,
        jsonEncode({
          'sound': sound,
          'silent': await isSilentAlerts(),
          'built': now.millisecondsSinceEpoch,
          ...alarm.toNativePlan(),
          'times': times,
        }),
      );
      await _native.invokeMethod('arm');
      _nativeOk = true;
    } catch (_) {
      _nativeOk = false;
    }
  }

  Future<bool> _armNativeTest(int seconds) async {
    try {
      // Make sure the sound choice is stored before the test fires.
      final prefs = await SharedPreferences.getInstance();
      Map<String, dynamic> plan = {'silent': false, 'times': []};
      final raw = prefs.getString(_nativePlanKey);
      if (raw != null) {
        try {
          plan = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        } catch (_) {}
      }
      plan['sound'] = await _nativeSoundName();
      plan['silent'] = await isSilentAlerts();
      await prefs.setString(_nativePlanKey, jsonEncode(plan));
      await _native.invokeMethod('test', {'seconds': seconds});
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String> _nativeSoundName() async {
    final source = await getAdhanFilePath();
    if (source == null) return '';
    if (!source.startsWith(_assetPrefix)) return 'file:$source';
    final asset = source.substring(_assetPrefix.length);
    for (final item in bundledSounds) {
      if (item.assetPath == asset) return item.rawResource;
    }
    return '';
  }

  /// Next native adhan alarm and how many days of stored times remain.
  Future<(DateTime?, int)> nativePlanStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_nativePlanKey);
    if (raw == null) return (null, 0);
    try {
      final times =
          (jsonDecode(raw)['times'] as List)
              .where((e) => e['p'] != fajrAlarmPlanId)
              .map((e) => (e['t'] as num).toInt())
              .where((t) => t > DateTime.now().millisecondsSinceEpoch)
              .toList()
            ..sort();
      if (times.isEmpty) return (null, 0);
      final days = DateTime.fromMillisecondsSinceEpoch(times.last)
          .difference(DateTime.now())
          .inDays;
      return (DateTime.fromMillisecondsSinceEpoch(times.first), days);
    } catch (_) {
      return (null, 0);
    }
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime at,
    required String payload,
    bool? silentOverride,
  }) async {
    final isAdhan = payload.startsWith('adhan:');
    final silent = silentOverride ?? await isSilentAlerts();
    // When the native alarm engine is armed it plays the adhan; the
    // notification then only shows text, so the two never overlap.
    final sound = isAdhan && !silent && !_nativeOk
        ? await _selectedBundledSound()
        : null;

    final AndroidNotificationDetails androidDetails;
    if (isAdhan && sound != null) {
      // One channel per recording: Android freezes a channel's sound after it is created.
      androidDetails = AndroidNotificationDetails(
        'thakkirni_adhan_v2_${sound.id}',
        'الأذان: ${sound.titleAr}',
        channelDescription: 'صوت الأذان عند دخول وقت الصلاة',
        importance: Importance.max,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
        sound: RawResourceAndroidNotificationSound(sound.rawResource),
        // Alarm audio stream: plays at alarm volume, not the (often muted)
        // notification volume.
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        actions: const [
          AndroidNotificationAction(
            'stop_adhan',
            'إيقاف الأذان',
            cancelNotification: true,
          ),
        ],
      );
    } else if (isAdhan && (silent || _nativeOk)) {
      androidDetails = const AndroidNotificationDetails(
        'thakkirni_adhan_silent',
        'تنبيه الصلاة (صامت)',
        channelDescription: 'تنبيه دخول وقت الصلاة بدون صوت الأذان',
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        playSound: false,
      );
    } else {
      androidDetails = const AndroidNotificationDetails(
        'thakkirni_prayer_times',
        'مواقيت الصلاة',
        channelDescription: 'تنبيهات دخول أوقات الصلوات والتذكير قبلها',
        importance: Importance.max,
        priority: Priority.high,
        enableVibration: true,
        playSound: true,
      );
    }
    final details = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: false,
        presentSound: true,
      ),
    );

    // Android 13+/14 can deny exact alarms. Fall back to an inexact (but still
    // delivered while idle) alarm instead of failing and losing the alert.
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    var canExact = true;
    if (androidPlugin != null) {
      try {
        canExact =
            (await androidPlugin.canScheduleExactNotifications()) ?? true;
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

  /// The selected bundled recording, or null when an imported file (which
  /// can only be previewed in the app) or nothing is selected.
  Future<AdhanBundledSound?> _selectedBundledSound() async {
    final source = await getAdhanFilePath();
    if (source == null || !source.startsWith(_assetPrefix)) return null;
    final asset = source.substring(_assetPrefix.length);
    for (final sound in bundledSounds) {
      if (sound.assetPath == asset) return sound;
    }
    return null;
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
