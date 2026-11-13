import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/location_service.dart';
import '../data/prayer_calculation_service.dart';
import '../domain/prayer_schedule.dart';

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());
final prayerCalculationServiceProvider = Provider<PrayerCalculationService>(
  (ref) => PrayerCalculationService(),
);
final madhabProvider = StateProvider<Madhab>((ref) => Madhab.shafi);
final prayerScheduleProvider = FutureProvider<PrayerSchedule>((ref) async {
  final location = await ref.watch(locationServiceProvider).getCurrentCoordinates();
  final madhab = ref.watch(madhabProvider);
  return ref.watch(prayerCalculationServiceProvider).calculate(
        coordinates: location,
        date: DateTime.now(),
        madhab: madhab,
      );
});
