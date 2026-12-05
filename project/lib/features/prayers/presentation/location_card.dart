// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'city_picker_sheet.dart';
import '../domain/prayer_schedule.dart';
import 'prayer_providers.dart';

/// Shows where prayer times and the Qibla come from, and lets the user refresh
/// the GPS fix or choose a city by hand. A manual city overrides GPS everywhere.
class LocationCard extends ConsumerWidget {
  const LocationCard({super.key, required this.schedule});
  final PrayerSchedule schedule;

  String _source() {
    if (schedule.manualName != null) return 'مدينة اخترتها: ${schedule.manualName}';
    final acc = schedule.accuracyMeters;
    final accText = acc == null ? '' : ' (دقة ±${acc.round()} م)';
    return 'GPS الهاتف$accText';
  }

  Future<void> _pickCity(BuildContext context, WidgetRef ref) async {
    final service = ref.read(locationServiceProvider);
    final chosen = await showCityPicker(context);
    if (chosen == null) return;
    await service.setManualLocation(
      chosen.displayName(true),
      chosen.latitude,
      chosen.longitude,
      timezone: chosen.timezone,
      countryCode: chosen.countryCode,
    );
    ref.invalidate(prayerScheduleProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.my_location_rounded, color: colors.primary),
            const SizedBox(width: 8),
            Expanded(child: Text('موقعك لحساب المواقيت والقبلة', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 8),
          Text(_source(), style: theme.textTheme.bodyMedium),
          Text(schedule.coordinatesLabel, textDirection: TextDirection.ltr, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          if (schedule.isMocked)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('تنبيه: الهاتف يبلغ أن هذا الموقع وهمي (Mock location). أوقفه من خيارات المطور أو اختر مدينتك.', style: theme.textTheme.bodySmall?.copyWith(color: colors.error)),
            ),
          if (!schedule.isMocked && (schedule.accuracyMeters ?? 0) > 3000)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('دقة الموقع ضعيفة، فقد تكون المواقيت غير دقيقة. اخرج للمكان المفتوح أو اختر مدينتك.', style: theme.textTheme.bodySmall?.copyWith(color: colors.error)),
            ),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(locationServiceProvider).clearManualLocation();
                ref.invalidate(prayerScheduleProvider);
              },
              icon: const Icon(Icons.gps_fixed_rounded),
              label: Text(schedule.manualName != null ? 'استخدام GPS' : 'تحديث الموقع'),
            ),
            OutlinedButton.icon(
              onPressed: () => _pickCity(context, ref),
              icon: const Icon(Icons.location_city_rounded),
              label: const Text('اختيار مدينة'),
            ),
          ]),
          const SizedBox(height: 6),
          Text('عند اختيار مدينة تُحسب المواقيت والقبلة لها بدل GPS.', style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
        ]),
      ),
    );
  }
}
