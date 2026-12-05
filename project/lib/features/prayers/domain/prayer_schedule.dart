// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/foundation.dart';

enum PrayerName { fajr, sunrise, dhuhr, asr, maghrib, isha }

@immutable
class PrayerEvent {
  const PrayerEvent({required this.name, required this.time, required this.isPrayer});

  final PrayerName name;
  final DateTime time;
  final bool isPrayer;

  String get arabicName => switch (name) {
        PrayerName.fajr => 'الفجر',
        PrayerName.sunrise => 'الشروق',
        PrayerName.dhuhr => 'الظهر',
        PrayerName.asr => 'العصر',
        PrayerName.maghrib => 'المغرب',
        PrayerName.isha => 'العشاء',
      };
}

@immutable
class PrayerSchedule {
  const PrayerSchedule({
    required this.events,
    required this.nextPrayer,
    required this.coordinatesLabel,
    required this.latitude,
    required this.longitude,
    required this.calculatedAt,
    this.accuracyMeters,
    this.isMocked = false,
    this.manualName,
    this.timezoneName,
    this.countryCode,
    this.methodAr,
    this.methodIsSuggested = true,
  });

  final List<PrayerEvent> events;
  final PrayerEvent nextPrayer;
  final String coordinatesLabel;
  final double latitude;
  final double longitude;
  final DateTime calculatedAt;
  final double? accuracyMeters;
  final bool isMocked;
  final String? manualName;
  final String? timezoneName;
  final String? countryCode;
  final String? methodAr;
  final bool methodIsSuggested;

  DateTime get sunrise => events.firstWhere((e) => e.name == PrayerName.sunrise).time;
  DateTime get sunset => events.firstWhere((e) => e.name == PrayerName.maghrib).time;
}
