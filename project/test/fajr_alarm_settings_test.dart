// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/prayers/domain/fajr_alarm_settings.dart';

void main() {
  final fajr = DateTime(2026, 12, 6, 5, 12);
  final now = DateTime(2026, 12, 5, 22, 0);

  test('a disabled alarm adds nothing to the plan', () {
    expect(
      fajrAlarmPlanEntries(
        fajr: fajr,
        settings: const FajrAlarmSettings(),
        now: now,
      ),
      isEmpty,
    );
  });

  test('the alarm rings the chosen minutes before Fajr', () {
    final entries = fajrAlarmPlanEntries(
      fajr: fajr,
      settings: const FajrAlarmSettings(enabled: true, minutesBefore: 15),
      now: now,
    );
    expect(entries, hasLength(1));
    expect(entries.single['p'], fajrAlarmPlanId);
    expect(
      DateTime.fromMillisecondsSinceEpoch(entries.single['t'] as int),
      DateTime(2026, 12, 6, 4, 57),
    );
  });

  test('zero minutes means the adhan itself and takes the Fajr slot', () {
    const settings = FajrAlarmSettings(enabled: true, minutesBefore: 0);
    expect(settings.replacesFajrAdhan, isTrue);
    final entries = fajrAlarmPlanEntries(fajr: fajr, settings: settings, now: now);
    expect(
      DateTime.fromMillisecondsSinceEpoch(entries.single['t'] as int),
      fajr,
    );
  });

  test('an alarm whose time already passed is skipped', () {
    expect(
      fajrAlarmPlanEntries(
        fajr: fajr,
        settings: const FajrAlarmSettings(enabled: true, minutesBefore: 60),
        now: DateTime(2026, 12, 6, 4, 30),
      ),
      isEmpty,
    );
  });

  test('only the offered offsets and snooze lengths are kept', () {
    const settings = FajrAlarmSettings(enabled: true);
    expect(settings.copyWith(minutesBefore: 17).minutesBefore, 15);
    expect(settings.copyWith(minutesBefore: 45).minutesBefore, 45);
    expect(settings.copyWith(snoozeMinutes: 7).snoozeMinutes, 5);
    expect(settings.copyWith(snoozeMinutes: 10).snoozeMinutes, 10);
  });

  test('the native plan carries the alarm sound, vibration and snooze', () {
    expect(
      const FajrAlarmSettings(
        enabled: true,
        sound: FajrAlarmSound.adhan,
        vibrate: false,
        snoozeMinutes: 10,
      ).toNativePlan(),
      {
        'alarmSound': 'adhan',
        'alarmVibrate': false,
        'alarmSnoozeMinutes': 10,
      },
    );
    expect(
      const FajrAlarmSettings(enabled: true).toNativePlan()['alarmSound'],
      'system',
    );
  });
}
