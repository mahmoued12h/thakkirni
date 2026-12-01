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
  String? _audioPath;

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
      _audioPath = await service.getSelectedAdhanSource();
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

  Future<void> _importAudio() async {
    try {
      final path = await ref.read(adhanAudioServiceProvider).importAdhanRecording();
      if (path != null && mounted) {
        setState(() => _audioPath = path);
        _showMessage('تم استيراد التسجيل لمعاينته داخل التطبيق. تشغيله تلقائيًا بالخلفية يحتاج تكاملًا خاصًا بكل نظام.');
      }
    } catch (error) {
      _showMessage('تعذر استيراد الملف: $error');
    }
  }

  Future<void> _previewAudio() async {
    try {
      await ref.read(adhanAudioServiceProvider).previewAdhan();
    } catch (error) {
      _showMessage(error.toString());
    }
  }

  String? get _selectedBundledId {
    final path = _audioPath;
    if (path == null || !path.startsWith('asset:')) return null;
    final asset = path.substring('asset:'.length);
    for (final sound in AdhanAudioService.bundledSounds) {
      if (sound.assetPath == asset) return sound.id;
    }
    return null;
  }

  String _selectionLabel() {
    final path = _audioPath;
    if (path == null) {
      return 'لم يتم اختيار تسجيل بعد. اختر تسجيلًا جاهزًا أو استورد ملف أذان واحد ومعاينته داخل التطبيق.';
    }
    final bundledId = _selectedBundledId;
    if (bundledId != null) {
      final sound = AdhanAudioService.bundledSounds
          .firstWhere((s) => s.id == bundledId);
      return 'تم اختيار تسجيل: ${sound.titleAr}';
    }
    return 'تم اختيار تسجيل: ${path.split('/').last}';
  }

  Future<void> _selectBundled(AdhanBundledSound sound) async {
    setState(() => _working = true);
    try {
      await ref.read(adhanAudioServiceProvider).selectBundledAdhan(sound.id);
      if (mounted) setState(() => _audioPath = 'asset:${sound.assetPath}');
    } catch (error) {
      _showMessage('تعذر اختيار التسجيل: $error');
    } finally {
      if (mounted) setState(() => _working = false);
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
                  Text('تسجيل الأذان للمعاينة', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(
                    _selectionLabel(),
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 6),
                  for (final sound in AdhanAudioService.bundledSounds)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _selectedBundledId == sound.id
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                  color: _selectedBundledId == sound.id
                      ? colors.primary
                      : colors.onSurfaceVariant,
                ),
                title: Text(sound.titleAr),
                subtitle: Text(sound.titleEn, style: theme.textTheme.bodySmall),
                onTap: _working ? null : () => _selectBundled(sound),
              ),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    OutlinedButton.icon(
                      onPressed: _working ? null : _importAudio,
                      icon: const Icon(Icons.audio_file_outlined),
                      label: const Text('استيراد تسجيل'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _audioPath == null ? null : _previewAudio,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('سماع'),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'ملاحظة مهمة: إشعارات النظام تُظهر تنبيه دخول الوقت. تشغيل تسجيل أذان كامل تلقائيًا والتطبيق مغلق يختلف حسب نظام التشغيل وإعدادات البطارية في هاتفك، لذلك لا يمكن ضمان تشغيل الأذان كاملًا عبر إشعار عادي. يمكنك سماع تسجيل الأذان كاملًا من زر "سماع" أعلاه.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
