// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import '../../../core/theme/motion_settings.dart';
import '../../../core/localization/digits.dart';
import 'package:flutter/material.dart';
import 'settings_extras.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_locale_controller.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/profile/profile_controller.dart';
import '../../../core/theme/app_palettes.dart';
import '../../../core/theme/theme_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(context);
    final locale = ref.watch(appLocaleProvider);
    final profileName = ref.watch(profileNameProvider);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          strings.settingsTitle,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(appText(context, 'الاسم الشخصي', 'Your name')),
            subtitle: Text(
              profileName ?? appText(context, 'لم تضف اسمًا بعد', 'No name added yet'),
            ),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () async {
              // Capture before the await so no BuildContext/ref is used after it.
              final notifier = ref.read(profileNameProvider.notifier);
              final value = await showDialog<String>(
                context: context,
                builder: (dialogContext) => _NameDialog(initialName: profileName ?? ''),
              );
              if (value != null) {
                await notifier.setName(value);
              }
            },
          ),
        ),
        const SizedBox(height: 20),
        Text(appText(context, 'المظهر', 'Theme'), style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(appText(context, 'اختر شكل التطبيق كاملًا: الألوان والخلفية والبطاقات.', 'Pick the look of the whole app: colors, background and cards.'),
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        for (final palette in allPalettes)
          _ThemeTile(
            palette: palette,
            selected: ref.watch(appThemeProvider) == palette.id,
            onTap: () => ref.read(appThemeProvider.notifier).select(palette.id),
          ),
        const SizedBox(height: 20),
        Card(
          child: SwitchListTile(
            title: Text(appText(context, 'تقليل الحركة', 'Reduce motion')),
            subtitle: Text(appText(context, 'يوقف حركة الخرز وتأثيرات الانزلاق. إعداد الهاتف لتقليل الحركة يُحترم أيضًا.', 'Stops bead sliding and trailing effects. The phone\'s own reduce-motion setting is also respected.')),
            value: ref.watch(reduceMotionProvider),
            onChanged: (v) => ref.read(reduceMotionProvider.notifier).set(v),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: SwitchListTile(
            title: Text(appText(context, 'الأرقام الغربية (0-9)', 'Western digits (0-9)')),
            subtitle: Text(appText(context, 'بدلًا من الأرقام العربية (٠-٩) في العدّادات والتقويم والقبلة والمصحف.', 'Instead of Arabic-Indic digits in counters, calendar, Qibla and the Mushaf.')),
            value: ref.watch(digitStyleProvider),
            onChanged: (v) => ref.read(digitStyleProvider.notifier).setWestern(v),
          ),
        ),
        const SizedBox(height: 20),
        Text(strings.chooseLanguage, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(strings.languageSaved, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              RadioListTile<String>(
                value: 'ar',
                groupValue: locale.languageCode,
                title: Text(strings.arabic),
                subtitle: Text(strings.languageArabicDescription),
                onChanged: (value) {
                  if (value != null) {
                    ref.read(appLocaleProvider.notifier).setLanguage(value);
                  }
                },
              ),
              const Divider(height: 1),
              RadioListTile<String>(
                value: 'en',
                groupValue: locale.languageCode,
                title: Text(strings.english),
                subtitle: Text(strings.languageEnglishDescription),
                onChanged: (value) {
                  if (value != null) {
                    ref.read(appLocaleProvider.notifier).setLanguage(value);
                  }
                },
              ),
            ],
          ),
        ),
        const SettingsExtras(),
      ],
    );
  }
}


/// Owns its TextEditingController so it is disposed with the dialog route, not
/// while the dialog is still animating out (disposing it right after showDialog
/// returned left a live TextField attached to a disposed controller).
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initialName});
  final String initialName;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(appText(context, 'كيف تحب أن نناديك؟', 'What should we call you?')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          hintText: appText(context, 'اكتب اسمك', 'Enter your name'),
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(appText(context, 'إلغاء', 'Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: Text(appText(context, 'حفظ', 'Save')),
        ),
      ],
    );
  }
}


class _ThemeTile extends StatelessWidget {
  const _ThemeTile({required this.palette, required this.selected, required this.onTap});

  final ThakkirniPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final current = context.pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: current.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? current.accent : current.line,
              width: selected ? 2.2 : 1,
            ),
          ),
          child: Row(children: [
            // Mini preview drawn in the previewed theme's own colors.
            Container(
              width: 74,
              height: 54,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: palette.scaffold,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.line),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(
                  flex: 3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: palette.heroGradient,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  flex: 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.card2,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                appText(context, palette.nameAr, palette.nameEn),
                style: TextStyle(color: current.ink, fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            if (selected) Icon(Icons.check_circle_rounded, color: current.accent),
          ]),
        ),
      ),
    );
  }
}
