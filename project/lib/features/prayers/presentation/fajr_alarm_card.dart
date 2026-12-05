// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_palettes.dart';
import '../data/fajr_alarm_settings_store.dart';
import '../data/location_service.dart';
import '../domain/fajr_alarm_settings.dart';
import 'adhan_settings_card.dart';
import 'prayer_providers.dart';

/// Plain Fajr alarm: an ordinary alarm clock that rings before Fajr and is
/// stopped or snoozed like any other alarm. No phrase or task to dismiss it.
class FajrAlarmCard extends ConsumerStatefulWidget {
  const FajrAlarmCard({super.key});

  @override
  ConsumerState<FajrAlarmCard> createState() => _FajrAlarmCardState();
}

class _FajrAlarmCardState extends ConsumerState<FajrAlarmCard> {
  final FajrAlarmSettingsStore _store = FajrAlarmSettingsStore();
  FajrAlarmSettings _settings = const FajrAlarmSettings();
  bool _loading = true;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await _store.load();
      if (!mounted) return;
      setState(() => _settings = settings);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _update(FajrAlarmSettings next) async {
    setState(() {
      _settings = next;
      _working = true;
    });
    try {
      await _store.save(next);
      await _reschedule();
    } catch (error) {
      _showMessage('تعذر حفظ إعداد منبه الفجر: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _reschedule() async {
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
  }

  Future<void> _testAlarm() async {
    setState(() => _working = true);
    try {
      final ok = await ref
          .read(adhanAudioServiceProvider)
          .scheduleFajrAlarmTest(seconds: 60);
      _showMessage(
        ok
            ? 'سيرنّ المنبه بعد دقيقة. اقفل الشاشة الآن لتجربته كما في الفجر.'
            : 'تعذر ضبط المنبه التجريبي على هذا الجهاز.',
      );
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _stopAlarm() async {
    await ref.read(adhanAudioServiceProvider).stopFajrAlarm();
    _showMessage('تم إيقاف المنبه');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  static String _arabicDigits(String value) {
    const western = '0123456789';
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    var out = value;
    for (var i = 0; i < western.length; i++) {
      out = out.replaceAll(western[i], eastern[i]);
    }
    return out;
  }

  String _offsetLabel(int minutes) =>
      minutes == 0 ? 'عند الأذان' : 'قبل ${_arabicDigits('$minutes')} د';

  Widget _chipGroup<T>({
    required String title,
    required List<T> values,
    required T selected,
    required String Function(T) label,
    required void Function(T) onSelected,
  }) {
    final theme = Theme.of(context);
    final pal = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: pal.ink,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final value in values)
              ChoiceChip(
                label: Text(label(value)),
                selected: value == selected,
                onSelected: _working ? null : (_) => onSelected(value),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pal = context.pal;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.alarm_rounded, color: colors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'منبه الفجر',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (_working)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'منبه عادي يوقظك للفجر: يرنّ في وقته، وتوقفه أو تغفو عنه كأي منبه.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تفعيل منبه الفجر'),
                    subtitle: const Text('يعمل دون إنترنت ولا يحتاج فتح التطبيق'),
                    value: _settings.enabled,
                    onChanged: _working
                        ? null
                        : (value) => _update(_settings.copyWith(enabled: value)),
                  ),
                  if (_settings.enabled) ...[
                    const Divider(),
                    _chipGroup<int>(
                      title: 'وقت المنبه',
                      values: FajrAlarmSettings.allowedMinutesBefore,
                      selected: _settings.minutesBefore,
                      label: _offsetLabel,
                      onSelected: (value) =>
                          _update(_settings.copyWith(minutesBefore: value)),
                    ),
                    const SizedBox(height: 12),
                    _chipGroup<FajrAlarmSound>(
                      title: 'صوت المنبه',
                      values: FajrAlarmSound.values,
                      selected: _settings.sound,
                      label: (value) => value == FajrAlarmSound.system
                          ? 'نغمة المنبه في الهاتف'
                          : 'صوت الأذان المختار',
                      onSelected: (value) =>
                          _update(_settings.copyWith(sound: value)),
                    ),
                    const SizedBox(height: 12),
                    _chipGroup<int>(
                      title: 'مدة الغفوة',
                      values: FajrAlarmSettings.allowedSnoozeMinutes,
                      selected: _settings.snoozeMinutes,
                      label: (value) => '${_arabicDigits('$value')} دقائق',
                      onSelected: (value) =>
                          _update(_settings.copyWith(snoozeMinutes: value)),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('اهتزاز مع الرنين'),
                      value: _settings.vibrate,
                      onChanged: _working
                          ? null
                          : (value) =>
                                _update(_settings.copyWith(vibrate: value)),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: _working ? null : _testAlarm,
                          icon: const Icon(Icons.alarm_on_rounded),
                          label: const Text('جرّب المنبه بعد دقيقة'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _working ? null : _stopAlarm,
                          icon: const Icon(Icons.volume_off_rounded),
                          label: const Text('إيقاف المنبه الآن'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: pal.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: pal.line),
                      ),
                      child: Text(
                        'المنبه مضبوط بمنبّه نظام دقيق، فيرنّ حتى لو كان التطبيق مغلقًا. '
                        'بعض الهواتف تمنع المنبهات الدقيقة إن لم تسمح بالتنبيهات أو أخرجت التطبيق من توفير البطارية، '
                        'فافتح دليل الخلفية في إعدادات الأذان وأكمل الخطوات. '
                        'عند اختيار «عند الأذان» يحل المنبه محل أذان الفجر، '
                        'وصوت الأذان يُشغّل مرة واحدة بينما نغمة الهاتف تستمر حتى توقفه أو تغفو.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}
