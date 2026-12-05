// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';
import '../data/companion_reminder.dart';
import 'companion_screen.dart';

/// Privacy and the two optional reminders. Everything here is local: no
/// account, no sync, no analytics.
class CompanionSettingsScreen extends StatefulWidget {
  const CompanionSettingsScreen({super.key});

  @override
  State<CompanionSettingsScreen> createState() =>
      _CompanionSettingsScreenState();
}

class _CompanionSettingsScreenState extends State<CompanionSettingsScreen> {
  final _reminder = CompanionReminder();
  bool _nudge = false;
  bool _evening = false;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final nudge = await _reminder.isOn(evening: false);
      final evening = await _reminder.isOn(evening: true);
      if (!mounted) return;
      setState(() {
        _nudge = nudge;
        _evening = evening;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle({required bool evening, required bool value}) async {
    setState(() {
      _busy = true;
      if (evening) {
        _evening = value;
      } else {
        _nudge = value;
      }
    });
    try {
      await _reminder.set(evening: evening, on: value);
    } catch (_) {
      if (mounted) {
        setState(() {
          if (evening) {
            _evening = !value;
          } else {
            _nudge = !value;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.of(context).isArabic
                  ? 'تعذر ضبط التذكير على هذا الجهاز.'
                  : 'Could not set the reminder on this device.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clear() async {
    setState(() => _busy = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(companionMoodPrefKey);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppStrings.of(context).isArabic
                ? 'تم مسح اختيارك من هذا الجهاز.'
                : 'Your check-in was cleared from this device.',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.of(context).isArabic
                  ? 'تعذر مسح الاختيار.'
                  : 'Could not clear the check-in.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'إعدادات الرفيق' : 'Companion settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _Card(
            title: ar ? 'كل شيء على جهازك' : 'Everything stays on your device',
            body: ar
                ? 'لا حساب، ولا إرسال لأي خادم، ولا تتبع. اختيار حالك محفوظ في هاتفك، ويمكنك مسحه في أي وقت.'
                : 'No account, nothing sent to any server, no tracking. Your check-in is stored on your phone and you can clear it any time.',
          ),
          const SizedBox(height: 12),
          if (_loading)
            const LinearProgressIndicator()
          else ...[
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    value: _nudge,
                    onChanged: _busy
                        ? null
                        : (value) => _toggle(evening: false, value: value),
                    title: Text(
                      ar ? 'تذكير يومي لطيف' : 'A gentle daily nudge',
                    ),
                    subtitle: Text(
                      ar
                          ? 'تنبيه هادئ مرة واحدة يوميًا، يمكن إيقافه في أي وقت.'
                          : 'One quiet reminder a day, off whenever you want.',
                    ),
                  ),
                  SwitchListTile(
                    value: _evening,
                    onChanged: _busy
                        ? null
                        : (value) => _toggle(evening: true, value: value),
                    title: Text(
                      ar
                          ? 'سؤال المساء (اختياري)'
                          : 'Evening question (optional)',
                    ),
                    subtitle: Text(
                      ar
                          ? 'سؤال هادئ قبل النوم، مفقفل افتراضيًا.'
                          : 'A quiet question before sleep, off by default.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              ar
                  ? 'التذكيرات مفقلة افتراضيًا، ولا يعمل أي منها إلا إذا شغّلته بنفسك.'
                  : 'Both reminders are off by default and only run if you turn them on.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: Text(ar ? 'مسح الاختيار' : 'Clear the check-in'),
                subtitle: Text(
                  ar
                      ? 'يحذف آخر حالة اخترتها من هذا الجهاز.'
                      : 'Removes the last state you picked from this device.',
                ),
                trailing: TextButton(
                  onPressed: _busy ? null : _clear,
                  child: Text(ar ? 'مسح' : 'Clear'),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _Card(
            title: ar ? 'حدود واضحة' : 'Clear limits',
            body: ar
                ? 'الرفيق يقدم دعمًا عامًا وروحيًا فقط: لا يفتي، ولا يشخّص الحالة النفسية، ولا يستبدل مساعدة المختص. إذا شعرت بضيق شديد أو خطر على سلامتك، تواصل فورًا مع شخص موثوق أو خدمة طوارئ محلية.'
                : 'The companion offers general spiritual support only: it does not issue religious rulings, assess mental health or replace professional care. If you feel severely distressed or unsafe, contact someone you trust or local emergency support.',
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(body, style: theme.textTheme.bodySmall?.copyWith(height: 1.6)),
          ],
        ),
      ),
    );
  }
}
