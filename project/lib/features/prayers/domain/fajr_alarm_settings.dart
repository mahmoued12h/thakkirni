// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
/// Which sound a plain Fajr alarm rings with.
enum FajrAlarmSound {
  /// The phone's own alarm tone, looping until it is stopped or snoozed.
  system,

  /// The adhan recording already chosen in the prayer settings, played once.
  adhan,
}

/// Settings for the plain Fajr wake-up alarm. It is an ordinary alarm: it
/// rings, and you stop it or snooze it like any alarm clock.
class FajrAlarmSettings {
  const FajrAlarmSettings({
    this.enabled = false,
    this.minutesBefore = 15,
    this.sound = FajrAlarmSound.system,
    this.vibrate = true,
    this.snoozeMinutes = 5,
  });

  /// Minutes before Fajr the alarm rings; 0 means at the adhan itself.
  static const List<int> allowedMinutesBefore = <int>[0, 5, 10, 15, 20, 30, 45, 60];
  static const List<int> allowedSnoozeMinutes = <int>[5, 10];

  final bool enabled;
  final int minutesBefore;
  final FajrAlarmSound sound;
  final bool vibrate;
  final int snoozeMinutes;

  /// At zero minutes the alarm rings at the adhan itself, so it takes the
  /// place of the Fajr adhan entry instead of playing over it.
  bool get replacesFajrAdhan => enabled && minutesBefore == 0;

  FajrAlarmSettings copyWith({
    bool? enabled,
    int? minutesBefore,
    FajrAlarmSound? sound,
    bool? vibrate,
    int? snoozeMinutes,
  }) {
    return FajrAlarmSettings(
      enabled: enabled ?? this.enabled,
      minutesBefore: allowedMinutesBefore.contains(minutesBefore)
          ? minutesBefore!
          : this.minutesBefore,
      sound: sound ?? this.sound,
      vibrate: vibrate ?? this.vibrate,
      snoozeMinutes: allowedSnoozeMinutes.contains(snoozeMinutes)
          ? snoozeMinutes!
          : this.snoozeMinutes,
    );
  }

  /// Extra fields the native alarm engine reads from the shared plan.
  Map<String, Object> toNativePlan() => <String, Object>{
    'alarmSound': sound == FajrAlarmSound.adhan ? 'adhan' : 'system',
    'alarmVibrate': vibrate,
    'alarmSnoozeMinutes': snoozeMinutes,
  };
}

/// Prayer id the native side recognises as the plain Fajr alarm.
const String fajrAlarmPlanId = 'fajr_alarm';

/// One plan entry for the alarm on [fajr]'s day, or an empty list when the
/// alarm is off or its time has already passed.
List<Map<String, Object>> fajrAlarmPlanEntries({
  required DateTime fajr,
  required FajrAlarmSettings settings,
  required DateTime now,
  String arabicName = 'منبه الفجر',
}) {
  if (!settings.enabled) return const <Map<String, Object>>[];
  final at = fajr.subtract(Duration(minutes: settings.minutesBefore));
  if (!at.isAfter(now)) return const <Map<String, Object>>[];
  return <Map<String, Object>>[
    <String, Object>{
      't': at.millisecondsSinceEpoch,
      'p': fajrAlarmPlanId,
      'ar': arabicName,
    },
  ];
}
