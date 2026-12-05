// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/habits/domain/habit_logic.dart';
import 'package:thakkirni/features/prayers/engine/prayer_engine.dart';
import 'package:thakkirni/features/prayers/engine/prayer_method.dart';

void main() {
  test('Umm al-Qura Ramadan Isha rule applies only to Umm al-Qura in Ramadan', () {
    expect(ummAlQuraRamadanIshaApplies(PrayerMethod.ummAlQura, 9), isTrue);
    expect(ummAlQuraRamadanIshaApplies(PrayerMethod.ummAlQura, 8), isFalse);
    expect(ummAlQuraRamadanIshaApplies(PrayerMethod.egyptian, 9), isFalse);
  });

  test('habit streaks', () {
    final today = DateTime(2026, 12, 2);
    final days = {'2026-12-02', '2026-12-01', '2026-11-30', '2026-11-27'};
    expect(habitCurrentStreak(days, today), 3);
    expect(habitBestStreak(days), 3);
    expect(habitLastDays(days, today).last, isTrue);
  });
}
