import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/adhan_audio_service.dart';
import '../data/location_service.dart';
import '../domain/prayer_schedule.dart';
import 'prayer_providers.dart';

final adhanAudioServiceProvider = Provider<AdhanAudioService>((ref) {
  final service = AdhanAudioService();
  ref.onDispose(() => service.dispose());
  return service;
});

class AdhanSettingsCard extends ConsumerStatefulWidget {
  const AdhanSettingsCard({super.key});

  @override
  ConsumerState<AdhanSettingsCard> createState() => _AdhanSettingsCardState();
}

class _AdhanSettingsCardState extends ConsumerState<AdhanSettingsCard> {
  static const _prayers = <PrayerName>[
    PrayerName.fajr,
    PrayerName.dhuhr,
    PrayerName.asr,
    PrayerName.maghrib,
    PrayerName.isha,
  ];

  final Map<PrayerName, bool> _enabled = {};
  bool _reminderEnabled = true;
  bool _loading = true;
  bool _working = false;
  final Map<PrayerName, String?> _audioPaths = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = ref.read(adhanAudioServiceProvider);
    try {
      await service.initialize();
      for (final prayer in _prayers) {
        _enabled[prayer] = await service.isPrayerEnabled(prayer);
      }
      _reminderEnabled = await service.isReminderEnabled();
      for (final prayer in _prayers) {
        _audioPaths[prayer] = await service.getAdhanFilePath(prayer: prayer);
      }
      await _reschedule();
    } catch (error) {
      _showMessage('تعذر إعداد الإشعارات: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reschedule() async {
    final schedule = await ref.read(prayerScheduleProvider.future);
    final coordinates = DeviceCoordinates(
      latitude: schedule.latitude,
      longitude: schedule.longitude,
    );
    await ref.read(adhanAudioServiceProvider).reschedulePrayerNotifications(
          coordinates: coordinates,
          madhab: ref.read(madhabProvider),
          calculationService: ref.read(prayerCalculationServiceProvider),
        );
  }

  Future<void> _setPrayer(PrayerName prayer, bool value) async {
    setState(() {
      _enabled[prayer] = value;
      _working = true;
    });
    try {
      await ref.read(adhanAudioServiceProvider).setPrayerEnabled(prayer, value);
      await _reschedule();
      _showMessage(value
          ? 'تم تفعيل تنبيه ${_arabicName(prayer)}'
          : 'تم إيقاف تنبيه ${_arabicName(prayer)}');
    } catch (error) {
      _showMessage('تعذرت إعادة جدولة المواقيت: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _setReminder(bool value) async {
    setState(() {
      _reminderEnabled = value;
      _working = true;
    });
    try {
      await ref.read(adhanAudioServiceProvider).setReminderEnabled(value);
      await _reschedule();
    } catch (error) {
      _showMessage('تعذر تحديث التذكير: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _importAudio(PrayerName prayer) async {
    try {
      final path = await ref.read(adhanAudioServiceProvider).importAdhanRecording(prayer: prayer);
      if (path != null && mounted) {
        setState(() => _audioPaths[prayer] = path);
        _showMessage('تم استيراد تسجيل صلاة ${_arabicName(prayer)} لمعاينته داخل التطبيق.');
      }
    } catch (error) {
      _showMessage('تعذر استيراد الملف: $error');
    }
  }

  Future<void> _previewAudio(PrayerName prayer) async {
    try {
      await ref.read(adhanAudioServiceProvider).previewAdhan(prayer: prayer);
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _arabicName(PrayerName prayer) => switch (prayer) {
        PrayerName.fajr => 'الفجر',
        PrayerName.dhuhr => 'الظهر',
        PrayerName.asr => 'العصر',
        PrayerName.maghrib => 'المغرب',
        PrayerName.isha => 'العشاء',
        PrayerName.sunrise => 'الشروق',
      };

  @override
  Widget build(BuildContext context) {
    ref.listen(madhabProvider, (previous, next) {
      if (previous != next && !_loading) _reschedule();
    });
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _loading
            ? const Center(child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.notifications_active_outlined, color: colors.primary),
                    const SizedBox(width: 8),
                    Expanded(child: Text('مواقيت الصلاة والتنبيهات', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
                    if (_working)
                      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  ]),
                  const SizedBox(height: 4),
                  Text('تفعيل تنبيه دخول الوقت لكل صلاة على حدة.', style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  ..._prayers.map((prayer) => SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text('صلاة ${_arabicName(prayer)}'),
                        subtitle: const Text('تنبيه عند دخول وقت الصلاة'),
                        value: _enabled[prayer] ?? true,
                        onChanged: _working ? null : (value) => _setPrayer(prayer, value),
                      )),
                  const Divider(),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تذكير قبل الصلاة بـ١٥ دقيقة'),
                    subtitle: const Text('رسالة لطيفة للاستعداد للصلاة'),
                    value: _reminderEnabled,
                    onChanged: _working ? null : _setReminder,
                  ),
                  const Divider(),
                  Text('تسجيل أذان مستقل لكل صلاة', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('يمكنك اختيار تسجيل مختلف للفجر والظهر والعصر والمغرب والعشاء، ثم معاينة كل تسجيل قبل استخدامه.', style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  ..._prayers.map((prayer) {
                    final path = _audioPaths[prayer];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('أذان ${_arabicName(prayer)}', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                            Text(path == null ? 'لم يتم اختيار تسجيل' : path.split('/').last,
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                          ])),
                          IconButton(
                            tooltip: 'استيراد تسجيل ${_arabicName(prayer)}',
                            onPressed: _working ? null : () => _importAudio(prayer),
                            icon: const Icon(Icons.audio_file_outlined),
                          ),
                          IconButton(
                            tooltip: 'معاينة أذان ${_arabicName(prayer)}',
                            onPressed: path == null ? null : () => _previewAudio(prayer),
                            icon: const Icon(Icons.play_circle_outline_rounded),
                          ),
                        ]),
                      ),
                    );
                  }),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'ملاحظة مهمة: إشعارات النظام تُظهر تنبيه دخول الوقت. تشغيل تسجيل أذان كامل تلقائيًا والتطبيق مغلق يختلف حسب نظام التشغيل؛ iOS يقيّد صوت الإشعار المخصص إلى ٣٠ ثانية، لذلك لا يمكن ضمان تشغيل الأذان كاملًا على النظامين عبر إشعار عادي.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
