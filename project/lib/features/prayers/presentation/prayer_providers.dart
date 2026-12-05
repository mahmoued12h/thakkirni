// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/location_service.dart';
import '../data/prayer_calculation_service.dart';
import '../data/prayer_settings_store.dart';
import '../domain/prayer_schedule.dart';

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());
final prayerCalculationServiceProvider = Provider<PrayerCalculationService>(
  (ref) => PrayerCalculationService(),
);
final madhabProvider = StateProvider<Madhab>((ref) => Madhab.shafi);
/// Bumped when the method, high-latitude rule or minute adjustments change.
final prayerSettingsRevisionProvider = StateProvider<int>((ref) => 0);
final prayerScheduleProvider = FutureProvider<PrayerSchedule>((ref) async {
  ref.watch(prayerSettingsRevisionProvider);
  await PrayerSettingsStore.load();
  final location = await ref.watch(locationServiceProvider).getCurrentCoordinates();
  final madhab = ref.watch(madhabProvider);
  return ref.watch(prayerCalculationServiceProvider).calculate(
        coordinates: location,
        madhab: madhab,
      );
});
