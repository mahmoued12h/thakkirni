// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';
import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_palettes.dart';
import '../../../core/localization/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/prayer_schedule.dart';
import 'prayer_providers.dart';
import 'adhan_settings_card.dart';
import 'fajr_alarm_card.dart';
import 'fasting_reminder_card.dart';
import 'location_card.dart';
import 'prayer_method_card.dart';
import 'prayer_log_card.dart';

class PrayersScreen extends ConsumerStatefulWidget {
  const PrayersScreen({super.key});

  @override
  ConsumerState<PrayersScreen> createState() => _PrayersScreenState();
}

class _PrayersScreenState extends ConsumerState<PrayersScreen> {
  Timer? _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  String _time(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final raw = '${hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} ${date.hour < 12 ? 'ص' : 'م'}';
    return raw.replaceAll('0', '٠').replaceAll('1', '١').replaceAll('2', '٢').replaceAll('3', '٣').replaceAll('4', '٤').replaceAll('5', '٥').replaceAll('6', '٦').replaceAll('7', '٧').replaceAll('8', '٨').replaceAll('9', '٩');
  }

  String _remaining(DateTime target) {
    final difference = target.difference(_now);
    if (difference.isNegative) return '00:00:00';
    final hours = difference.inHours.toString().padLeft(2, '0');
    final minutes = (difference.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (difference.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(prayerScheduleProvider);
    final madhab = ref.watch(madhabProvider);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(prayerScheduleProvider),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
        children: [
          Text(appText(context, 'الصلاة والأذان', 'Prayer & adhan'), style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(appText(context, 'مواقيت تُحسب على جهازك دون الحاجة إلى الإنترنت', 'Prayer times are calculated on your device, even offline'), style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 18),
          Card(
            color: colors.primary,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: schedule.when(
                loading: () => const _CenteredMessage(icon: Icons.location_searching, title: 'جارٍ تحديد موقعك…', subtitle: 'اسمح بالوصول للموقع لحساب المواقيت بدقة'),
                error: (error, _) => _CenteredMessage(
                  icon: Icons.location_off_outlined,
                  title: appText(context, 'نحتاج إلى موقعك لحساب المواقيت', 'Location is needed to calculate prayer times'),
                  subtitle: error.toString(),
                  action: TextButton.icon(
                    onPressed: () => ref.invalidate(prayerScheduleProvider),
                    icon: const Icon(Icons.my_location),
                    label: Text(appText(context, 'تحديد موقعي', 'Locate me')),
                    style: TextButton.styleFrom(foregroundColor: context.pal.onHero),
                  ),
                ),
                data: (value) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appText(context, 'الصلاة القادمة: ${value.nextPrayer.arabicName}', 'Next prayer: ${switch (value.nextPrayer.name) {
          PrayerName.fajr => 'Fajr', PrayerName.sunrise => 'Sunrise',
          PrayerName.dhuhr => 'Dhuhr', PrayerName.asr => 'Asr',
          PrayerName.maghrib => 'Maghrib', PrayerName.isha => 'Isha',
        }}'), style: theme.textTheme.titleMedium?.copyWith(color: context.pal.onHeroMuted)),
                    const SizedBox(height: 8),
                    Text(_remaining(value.nextPrayer.time), textDirection: TextDirection.ltr, style: theme.textTheme.displaySmall?.copyWith(color: context.pal.onHero, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('موعدها ${_time(value.nextPrayer.time)}', style: theme.textTheme.bodyLarge?.copyWith(color: context.pal.onHero)),
                    const SizedBox(height: 12),
                    Text('الموقع: ${value.coordinatesLabel}', style: theme.textTheme.labelSmall?.copyWith(color: context.pal.onHeroMuted)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          schedule.maybeWhen(data: (value) => Column(children: [LocationCard(schedule: value), const SizedBox(height: 8), PrayerMethodCard(schedule: value)]), orElse: () => const SizedBox.shrink()),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(appText(context, 'طريقة حساب العصر', 'Asr calculation method')),
                const SizedBox(height: 8),
                SegmentedButton<Madhab>(
                  segments: [
                    ButtonSegment(value: Madhab.shafi, label: Text(appText(context, 'شافعي', 'Shafi’i'))),
                    ButtonSegment(value: Madhab.hanafi, label: Text(appText(context, 'حنفي', 'Hanafi'))),
                  ],
                  selected: {madhab},
                  onSelectionChanged: (selection) {
                    ref.read(madhabProvider.notifier).state = selection.first;
                    ref.invalidate(prayerScheduleProvider);
                  },
                ),
                const SizedBox(height: 8),
                Text('طريقة الحساب: الهيئة المصرية العامة للمساحة', style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Text(appText(context, 'مواقيت اليوم', 'Today’s prayer times'), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          schedule.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
            error: (_, __) => const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('ستظهر المواقيت بعد السماح باستخدام الموقع.'))),
            data: (value) => Column(children: value.events.map((event) => _PrayerTimeTile(
              event: event,
              time: _time(event.time),
              isNext: event.name == value.nextPrayer.name && value.nextPrayer.time.day == event.time.day,
            )).toList()),
          ),
          const SizedBox(height: 14),
          const PrayerLogCard(),
          const SizedBox(height: 12),
          const FajrAlarmCard(),
          const SizedBox(height: 8),
          const AdhanSettingsCard(),
          const SizedBox(height: 12),
          const FastingReminderCard(),
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.wb_sunny_outlined, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text('الشروق ليس صلاة، لذلك لا يُجدول له أذان.', style: theme.textTheme.bodySmall)),
          ]),
        ],
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({required this.icon, required this.title, required this.subtitle, this.action});
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Column(children: [
    Icon(icon, color: context.pal.onHero, size: 34),
    const SizedBox(height: 8),
    Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: context.pal.onHero, fontWeight: FontWeight.bold)),
    const SizedBox(height: 6),
    Text(subtitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.pal.onHeroMuted)),
    if (action != null) ...[const SizedBox(height: 8), action!],
  ]);
}

class _PrayerTimeTile extends StatelessWidget {
  const _PrayerTimeTile({required this.event, required this.time, required this.isNext});
  final PrayerEvent event;
  final String time;
  final bool isNext;

  IconData get _icon => switch (event.name) {
    PrayerName.fajr => Icons.nightlight_round,
    PrayerName.sunrise => Icons.wb_twilight_rounded,
    PrayerName.dhuhr => Icons.wb_sunny_rounded,
    PrayerName.asr => Icons.sunny_snowing,
    PrayerName.maghrib => Icons.wb_twilight,
    PrayerName.isha => Icons.nights_stay_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: isNext ? colors.primaryContainer : null,
      child: ListTile(
        leading: Icon(_icon, color: isNext ? colors.primary : colors.secondary),
        title: Text(event.arabicName, style: TextStyle(fontWeight: isNext ? FontWeight.bold : FontWeight.w500)),
        subtitle: event.isPrayer ? null : const Text('حدث شمسي'),
        trailing: Text(time, textDirection: TextDirection.ltr, style: TextStyle(fontWeight: FontWeight.bold, color: isNext ? colors.primary : null)),
      ),
    );
  }
}
