// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';

const welcomeCheckinEnabledKey = 'welcome_checkin_enabled_v1';
const _lastDayKey = 'welcome_checkin_last_day_v1';
const _moodKey = 'private_mood_checkin_v1';

const _moods = [
  ('هادئ', 'Calm', '🌿'),
  ('ممتن', 'Grateful', '🤍'),
  ('متفائل', 'Hopeful', '☀️'),
  ('متعب', 'Tired', '🌙'),
  ('قلق', 'Worried', '🫧'),
  ('حزين', 'Sad', '💙'),
];

/// Shows a short, optional welcome the first time the app opens each day.
/// The answer is saved only on this device, under the same key as the home
/// mood card, so the home screen then shows matching companions.
Future<void> maybeShowWelcomeCheckin(BuildContext context, {String? name}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(welcomeCheckinEnabledKey) ?? true)) return;
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    if (prefs.getString(_lastDayKey) == today) return;
    await prefs.setString(_lastDayKey, today);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final arabic = AppStrings.of(sheetContext).isArabic;
        final hour = now.hour;
        final greeting = hour < 12
            ? appText(sheetContext, 'صباح الخير', 'Good morning')
            : hour < 18
                ? appText(sheetContext, 'مرحبًا', 'Hello')
                : appText(sheetContext, 'مساء الخير', 'Good evening');
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                name == null || name.isEmpty ? greeting : '$greeting يا $name',
                style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(appText(sheetContext, 'كيف حالك اليوم؟ اختيارك يبقى على جهازك فقط.', 'How are you today? Your answer stays on this device only.')),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in _moods)
                  ActionChip(
                    label: Text('${m.$3} ${arabic ? m.$1 : m.$2}'),
                    onPressed: () async {
                      try {
                        await prefs.setString(_moodKey, m.$2);
                      } catch (_) {}
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                  ),
              ]),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  child: Text(appText(sheetContext, 'لاحقًا', 'Later')),
                ),
              ),
            ]),
          ),
        );
      },
    );
  } catch (_) {}
}
