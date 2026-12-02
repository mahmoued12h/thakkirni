// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:adhan_dart/adhan_dart.dart' show Prayer;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/prayer_settings_store.dart';
import '../domain/prayer_schedule.dart';
import '../engine/prayer_method.dart';
import 'prayer_providers.dart';

/// Calculation method, high-latitude rule and per-prayer minute corrections.
class PrayerMethodCard extends ConsumerWidget {
  const PrayerMethodCard({super.key, required this.schedule});
  final PrayerSchedule schedule;

  static const _prayerNames = {
    Prayer.fajr: 'الفجر',
    Prayer.sunrise: 'الشروق',
    Prayer.dhuhr: 'الظهر',
    Prayer.asr: 'العصر',
    Prayer.maghrib: 'المغرب',
    Prayer.isha: 'العشاء',
  };

  void _changed(WidgetRef ref) {
    ref.read(prayerSettingsRevisionProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final suggested = suggestMethodForCountry(schedule.countryCode);
    final chosen = PrayerSettingsStore.method;
    return Card(
      child: ExpansionTile(
        leading: Icon(Icons.calculate_rounded, color: colors.primary),
        title: Text('طريقة حساب المواقيت', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
        subtitle: Text(
          '${schedule.methodAr ?? suggested.nameAr}${schedule.methodIsSuggested ? ' (مقترحة لبلدك)' : ''}',
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('الطريقة'),
          const SizedBox(height: 6),
          DropdownButtonFormField<PrayerMethod?>(
            value: chosen,
            isExpanded: true,
            decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
            items: [
              DropdownMenuItem<PrayerMethod?>(value: null, child: Text('تلقائي (${suggested.nameAr})')),
              for (final m in PrayerMethod.values) DropdownMenuItem<PrayerMethod?>(value: m, child: Text(m.nameAr)),
            ],
            onChanged: (value) async {
              await PrayerSettingsStore.setMethod(value);
              _changed(ref);
            },
          ),
          const SizedBox(height: 6),
          Text(
            'الاقتراح حسب الدولة فقط. إن كان في بلدك جهة رسمية أو مسجد تتبعه، اختر طريقتها.',
            style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          const Text('البلاد البعيدة شمالًا (الفجر والعشاء)'),
          const SizedBox(height: 6),
          DropdownButtonFormField<HighLatitudeChoice>(
            value: PrayerSettingsStore.highLatitude,
            isExpanded: true,
            decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
            items: [for (final h in HighLatitudeChoice.values) DropdownMenuItem(value: h, child: Text(h.nameAr))],
            onChanged: (value) async {
              if (value == null) return;
              await PrayerSettingsStore.setHighLatitude(value);
              _changed(ref);
            },
          ),
          const SizedBox(height: 14),
          const Text('تعديل بالدقائق لكل صلاة'),
          for (final p in PrayerSettingsStore.adjustable)
            Row(children: [
              Expanded(child: Text(_prayerNames[p]!)),
              IconButton(
                tooltip: 'أنقص دقيقة',
                icon: const Icon(Icons.remove_circle_outline_rounded),
                onPressed: () async {
                  await PrayerSettingsStore.setAdjustment(p, (PrayerSettingsStore.adjustments[p] ?? 0) - 1);
                  _changed(ref);
                },
              ),
              SizedBox(
                width: 44,
                child: Text('${PrayerSettingsStore.adjustments[p] ?? 0}', textAlign: TextAlign.center, textDirection: TextDirection.ltr),
              ),
              IconButton(
                tooltip: 'زِد دقيقة',
                icon: const Icon(Icons.add_circle_outline_rounded),
                onPressed: () async {
                  await PrayerSettingsStore.setAdjustment(p, (PrayerSettingsStore.adjustments[p] ?? 0) + 1);
                  _changed(ref);
                },
              ),
            ]),
          if (schedule.timezoneName != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('المنطقة الزمنية المستخدمة: ${schedule.timezoneName}', textDirection: TextDirection.ltr, style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
            ),
        ],
      ),
    );
  }
}
