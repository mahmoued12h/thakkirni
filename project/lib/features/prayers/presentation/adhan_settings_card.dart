// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';

import '../../../core/theme/app_palettes.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/adhan_audio_service.dart';
import '../data/location_service.dart';
import '../domain/prayer_schedule.dart';
import 'adhan_background_guide.dart';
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
  bool _silent = false;
  String? _audioPath;
  bool? _notificationsOk;
  bool? _exactOk;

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
      _silent = await service.isSilentAlerts();
      _audioPath = await service.getSelectedAdhanSource();
      await _refreshPermissions();
      await _reschedule();
    } catch (error) {
      _showMessage('تعذر إعداد الإشعارات: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _refreshPermissions() async {
    final status = await ref.read(adhanAudioServiceProvider).permissionStatus();
    if (!mounted) return;
    setState(() {
      _notificationsOk = status.$1;
      _exactOk = status.$2;
    });
  }

  Future<void> _fixPermissions() async {
    await ref.read(adhanAudioServiceProvider).requestPermissions();
    await _refreshPermissions();
  }

  Future<void> _testAdhan() async {
    try {
      await ref.read(adhanAudioServiceProvider).scheduleTestAdhan();
      _showMessage(
        'سيبدأ الأذان بعد 10 ثوانٍ. أغلق التطبيق واقفل الشاشة لتجربه كوقت صلاة حقيقي.',
      );
    } catch (error) {
      _showMessage('تعذرت تجربة الأذان: $error');
    }
  }

  Future<void> _testAdhanMinute() async {
    try {
      await ref.read(adhanAudioServiceProvider).scheduleTestAdhan(seconds: 60);
      _showMessage(
        'سيصلك الأذان بعد دقيقة. اقفل الشاشة الآن وانتظر: هذا أقرب اختبار لوقت صلاة حقيقي.',
      );
    } catch (error) {
      _showMessage('تعذرت تجربة الأذان: $error');
    }
  }

  Future<void> _showPending() async {
    try {
      final (next, daysLeft) = await ref
          .read(adhanAudioServiceProvider)
          .nativePlanStatus();
      if (next != null) {
        final hh = next.hour.toString().padLeft(2, '0');
        final mm = next.minute.toString().padLeft(2, '0');
        _showMessage(
          'الأذان القادم: ${next.year}/${next.month}/${next.day} الساعة $hh:$mm. '
                  'أوقات محفوظة على الجهاز لحوالي $daysLeft يومًا' +
              (daysLeft < 7 ? ' (افتح التطبيق مرة لتجديدها).' : '.'),
        );
        return;
      }
      final (count, titles) = await ref
          .read(adhanAudioServiceProvider)
          .pendingAdhanSummary();
      _showMessage(
        count == 0
            ? 'لا يوجد أذان مجدول الآن. أغلق التطبيق وافتحه من جديد ثم أعد الفحص.'
            : 'مجدول $count أذان. التالي: ${titles.join(' · ')}',
      );
    } catch (error) {
      _showMessage('تعذر قراءة الأذان المجدول: $error');
    }
  }

  Future<void> _reschedule() async {
    final schedule = await ref.read(prayerScheduleProvider.future);
    final coordinates = DeviceCoordinates(
      latitude: schedule.latitude,
      longitude: schedule.longitude,
      timezone: schedule.timezoneName,
      countryCode: schedule.countryCode,
    );
    await ref
        .read(adhanAudioServiceProvider)
        .reschedulePrayerNotifications(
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
      _showMessage(
        value
            ? 'تم تفعيل تنبيه ${_arabicName(prayer)}'
            : 'تم إيقاف تنبيه ${_arabicName(prayer)}',
      );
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
      final path = await ref
          .read(adhanAudioServiceProvider)
          .importAdhanRecording();
      if (path != null && mounted) {
        setState(() => _audioPath = path);
        _showMessage(
          'تم استيراد التسجيل لمعاينته داخل التطبيق. تشغيله تلقائيًا بالخلفية يحتاج تكاملًا خاصًا بكل نظام.',
        );
      }
    } catch (error) {
      _showMessage('تعذر استيراد الملف: $error');
    }
  }

  Future<void> _setSilent(bool value) async {
    setState(() {
      _silent = value;
      _working = true;
    });
    try {
      await ref.read(adhanAudioServiceProvider).setSilentAlerts(value);
      await _reschedule();
    } catch (error) {
      _showMessage('تعذر تحديث الإعداد: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _stopAdhan() async {
    await ref.read(adhanAudioServiceProvider).stopAdhanNow();
    _showMessage('تم إيقاف الأذان');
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
      final sound = AdhanAudioService.bundledSounds.firstWhere(
        (s) => s.id == bundledId,
      );
      return 'تم اختيار تسجيل: ${sound.titleAr}';
    }
    return 'تم اختيار تسجيل: ${path.split('/').last}';
  }

  final Set<String> _creditsOpen = {};

  Widget _soundCard(BuildContext context, AdhanBundledSound sound) {
    final pal = context.pal;
    final selected = _selectedBundledId == sound.id;
    final open = _creditsOpen.contains(sound.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: pal.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? pal.accent : pal.line,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: _working ? null : () => _selectBundled(sound),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 14, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: pal.accent,
                        foregroundColor: pal.onAccent,
                      ),
                      tooltip: 'سماع',
                      icon: const Icon(Icons.play_arrow_rounded),
                      onPressed: _working
                          ? null
                          : () async {
                              if (!selected) await _selectBundled(sound);
                              await _previewAudio();
                            },
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sound.shortNameAr ?? sound.titleAr,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: pal.ink,
                                ),
                          ),
                          if (sound.durationAr != null)
                            Text(
                              'المدة ${sound.durationAr}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: pal.inkMuted),
                            ),
                        ],
                      ),
                    ),
                    if (selected)
                      Icon(Icons.check_circle_rounded, color: pal.accent),
                  ],
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      foregroundColor: pal.inkMuted,
                    ),
                    onPressed: () => setState(
                      () => open
                          ? _creditsOpen.remove(sound.id)
                          : _creditsOpen.add(sound.id),
                    ),
                    child: Text(
                      open ? 'الاعتماد (إخفاء)' : 'الاعتماد',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                if (open)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${sound.titleEn}, ${sound.license}',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: pal.inkMuted),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _selectBundled(AdhanBundledSound sound) async {
    setState(() => _working = true);
    try {
      await ref.read(adhanAudioServiceProvider).selectBundledAdhan(sound.id);
      await ref.read(adhanAudioServiceProvider).stopAdhanNow();
      if (mounted) setState(() => _audioPath = 'asset:${sound.assetPath}');
      await _reschedule();
    } catch (error) {
      _showMessage('تعذر اختيار التسجيل: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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
    ref.listen(prayerSettingsRevisionProvider, (previous, next) {
      if (previous != next && !_loading) _reschedule();
    });
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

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
                      Icon(
                        Icons.notifications_active_outlined,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'مواقيت الصلاة والتنبيهات',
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
                    'تفعيل تنبيه دخول الوقت لكل صلاة على حدة.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._prayers.map(
                    (prayer) => SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text('صلاة ${_arabicName(prayer)}'),
                      subtitle: const Text('تنبيه عند دخول وقت الصلاة'),
                      value: _enabled[prayer] ?? true,
                      onChanged: _working
                          ? null
                          : (value) => _setPrayer(prayer, value),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تذكير قبل الصلاة بـ١٥ دقيقة'),
                    subtitle: const Text('رسالة لطيفة للاستعداد للصلاة'),
                    value: _reminderEnabled,
                    onChanged: _working ? null : _setReminder,
                  ),
                  const Divider(),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تنبيه صامت بدون صوت الأذان'),
                    subtitle: const Text(
                      'يظهر إشعار الوقت فقط، دون تشغيل الأذان',
                    ),
                    value: _silent,
                    onChanged: _working ? null : _setSilent,
                  ),
                  const Divider(),
                  Text(
                    'صوت الأذان',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectionLabel(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final sound in AdhanAudioService.bundledSounds)
                    _soundCard(context, sound),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _working ? null : _importAudio,
                        icon: const Icon(Icons.audio_file_outlined),
                        label: const Text('استيراد تسجيل'),
                      ),
                      StreamBuilder<bool>(
                        stream: ref
                            .read(adhanAudioServiceProvider)
                            .previewPlaying,
                        initialData: false,
                        builder: (context, snapshot) {
                          final playing = snapshot.data ?? false;
                          return FilledButton.tonalIcon(
                            onPressed: _audioPath == null
                                ? null
                                : _previewAudio,
                            icon: Icon(
                              playing
                                  ? Icons.stop_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(playing ? 'إيقاف' : 'سماع'),
                          );
                        },
                      ),
                      OutlinedButton.icon(
                        onPressed: _testAdhan,
                        icon: const Icon(Icons.notifications_active_rounded),
                        label: const Text('جرّب الأذان بعد 10 ثوانٍ'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _testAdhanMinute,
                        icon: const Icon(Icons.lock_clock_rounded),
                        label: const Text(
                          'جرّب الأذان بعد دقيقة (مع قفل الشاشة)',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _showPending,
                        icon: const Icon(Icons.fact_check_rounded),
                        label: const Text('فحص الأذان المجدول'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _stopAdhan,
                        icon: const Icon(Icons.volume_off_rounded),
                        label: const Text('إيقاف الأذان الآن'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_notificationsOk == false || _exactOk == false)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _notificationsOk == false
                                ? 'الإشعارات مغلقة للتطبيق، فلن يصدر الأذان. فعّلها من إعدادات الهاتف.'
                                : 'تنبيه المنبّه الدقيق غير مسموح، فقد يتأخر الأذان عن وقته. اسمح به من الإعدادات.',
                            style: theme.textTheme.bodySmall,
                          ),
                          TextButton(
                            onPressed: _fixPermissions,
                            child: const Text('السماح الآن'),
                          ),
                        ],
                      ),
                    ),
                  const AdhanBackgroundGuide(),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'عند دخول الوقت يصدر الأذان المختار مع الإشعار، ويمكنك إيقافه بزر "إيقاف الأذان" في الإشعار أو بإزالته، أو تفعيل التنبيه الصامت. قد يمنع توفير البطارية في بعض الهواتف تشغيل الصوت أو الإشعار في وقته. الملف الذي تستورده يُستخدم للمعاينة داخل التطبيق فقط.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
