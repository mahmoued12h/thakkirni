// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';
import '../domain/mood_companion_content.dart';
import 'companion_screen.dart';
import 'companion_settings_screen.dart';

/// The optional check-in card on Home. It stays light: the saved state, the
/// note, and a way into the full companion view with its sourced list.
class MoodCheckinCard extends ConsumerStatefulWidget {
  const MoodCheckinCard({super.key});

  @override
  ConsumerState<MoodCheckinCard> createState() => _MoodCheckinCardState();
}

class _MoodCheckinCardState extends ConsumerState<MoodCheckinCard> {
  String? _selected;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(companionMoodPrefKey);
      if (!mounted) return;
      setState(() {
        _selected = moodOptions.any((option) => option.$2 == saved)
            ? saved
            : null;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save(String value) async {
    setState(() {
      _saving = true;
      _selected = value;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(companionMoodPrefKey, value);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.of(context).isArabic
                  ? 'تعذر حفظ اختيارك على هذا الجهاز.'
                  : 'Could not save your check-in on this device.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openCompanion() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CompanionScreen(initialMood: _selected),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CompanionSettingsScreen()),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.favorite_outline, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ar
                        ? 'رفيقك الروحي · كيف حال قلبك؟'
                        : 'Your spiritual companion · How are you?',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: ar ? 'إعدادات الرفيق' : 'Companion settings',
                  visualDensity: VisualDensity.compact,
                  iconSize: 20,
                  icon: const Icon(Icons.tune_rounded),
                  onPressed: _openSettings,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              ar
                  ? 'مساحة اختيارية لك، بلا أحكام أو تقييم. اختيارك محفوظ على جهازك فقط.'
                  : 'An optional, judgment-free check-in. Your choice stays on this device.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (_loading)
              const LinearProgressIndicator()
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: moodOptions
                    .map(
                      (option) => ChoiceChip(
                        label: Text(
                          '${option.$3} ${ar ? option.$1 : option.$2}',
                        ),
                        selected: _selected == option.$2,
                        onSelected: _saving ? null : (_) => _save(option.$2),
                      ),
                    )
                    .toList(),
              ),
            if (_selected != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ar ? 'رسالة لك' : 'A note for you',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(moodCompanionMessage(_selected!, arabic: ar)),
                  ],
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: _openCompanion,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text(ar ? 'افتح الرفيق الروحي' : 'Open the companion'),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              ar
                  ? 'هذا الرفيق يقدم دعمًا عامًا وروحيًا فقط، ولا يفتي ولا يشخّص الحالة النفسية ولا يستبدل مساعدة المختص.'
                  : 'This companion offers general spiritual support only. It does not issue religious rulings, assess mental health or replace professional care.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
