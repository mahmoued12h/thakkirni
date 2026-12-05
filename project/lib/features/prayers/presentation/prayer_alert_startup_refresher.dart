// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'adhan_settings_card.dart' show adhanAudioServiceProvider;
import '../data/location_service.dart';
import 'fasting_reminder_card.dart' show fastingReminderServiceProvider;
import 'prayer_providers.dart';

/// Wraps the app shell and refreshes the scheduled prayer notifications each
/// time the app starts or returns to the foreground, so alerts do not stop
/// after the last scheduled day. It only runs once the user has already set up
/// prayer alerts (any alert setting saved), so it never asks for location or
/// notification permission by surprise.
class PrayerAlertStartupRefresher extends ConsumerStatefulWidget {
  const PrayerAlertStartupRefresher({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<PrayerAlertStartupRefresher> createState() =>
      _PrayerAlertStartupRefresherState();
}

class _PrayerAlertStartupRefresherState
    extends ConsumerState<PrayerAlertStartupRefresher>
    with WidgetsBindingObserver {
  bool _running = false;
  DateTime? _lastRun;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<bool> _userConfiguredAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey('adhan_audio_path') ||
        prefs.containsKey('prayer_reminder_enabled') ||
        prefs.getKeys().any((key) => key.startsWith('adhan_enabled_'));
  }

  Future<void> _refresh() async {
    final last = _lastRun;
    if (_running ||
        (last != null &&
            DateTime.now().difference(last) < const Duration(hours: 6))) {
      return;
    }
    _running = true;
    try {
      try {
        await ref.read(fastingReminderServiceProvider).refreshIfEnabled();
      } catch (_) {}
      if (!await _userConfiguredAlerts()) return;
      final schedule = await ref.read(prayerScheduleProvider.future);
      await ref
          .read(adhanAudioServiceProvider)
          .reschedulePrayerNotifications(
            coordinates: DeviceCoordinates(
              latitude: schedule.latitude,
              longitude: schedule.longitude,
              timezone: schedule.timezoneName,
              countryCode: schedule.countryCode,
            ),
            madhab: ref.read(madhabProvider),
            calculationService: ref.read(prayerCalculationServiceProvider),
          );
      _lastRun = DateTime.now();
    } catch (_) {
      // Best effort: the prayers screen shows setup errors to the user.
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
