import 'package:flutter/material.dart';
import '../../../core/profile/profile_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_locale_controller.dart';
import '../../../core/localization/app_strings.dart';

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
        Text(strings.settingsTitle, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(appText(context, 'الاسم الشخصي', 'Your name')),
            subtitle: Text(profileName ?? appText(context, 'لم تضف اسمًا بعد', 'No name added yet')),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () async {
              final controller = TextEditingController(text: profileName ?? '');
              final value = await showDialog<String>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: Text(appText(dialogContext, 'كيف تحب أن نناديك؟', 'What should we call you?')),
                  content: TextField(
                    controller: controller,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: appText(dialogContext, 'اكتب اسمك', 'Enter your name'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(appText(dialogContext, 'إلغاء', 'Cancel')),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
                      child: Text(appText(dialogContext, 'حفظ', 'Save')),
                    ),
                  ],
                ),
              );
              if (value != null) await ref.read(profileNameProvider.notifier).setName(value);
            },
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
            title: Text(appText(context, 'الاسم الشخصي', 'Your name')),
            subtitle: Text(profileName ?? appText(context, 'لم تضف اسمًا بعد', 'No name added yet')),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () async {
              final controller = TextEditingController(text: profileName ?? '');
              final value = await showDialog<String>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: Text(appText(dialogContext, 'كيف تحب أن نناديك؟', 'What should we call you?')),
                  content: TextField(
                    controller: controller,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      hintText: appText(dialogContext, 'اكتب اسمك', 'Enter your name'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(appText(dialogContext, 'إلغاء', 'Cancel')),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
                      child: Text(appText(dialogContext, 'حفظ', 'Save')),
                    ),
                  ],
                ),
              );
              if (value != null) await ref.read(profileNameProvider.notifier).setName(value);
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(strings.chooseLanguage, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(strings.languageSaved, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        Card(
          child: Column(children: [
            RadioListTile<String>(
              value: 'ar',
              groupValue: locale.languageCode,
              title: Text(strings.arabic),
              subtitle: Text(strings.languageArabicDescription),
              onChanged: (value) { if (value != null) ref.read(appLocaleProvider.notifier).setLanguage(value); },
            ),
            const Divider(height: 1),
            RadioListTile<String>(
              value: 'en',
              groupValue: locale.languageCode,
              title: Text(strings.english),
              subtitle: Text(strings.languageEnglishDescription),
              onChanged: (value) { if (value != null) ref.read(appLocaleProvider.notifier).setLanguage(value); },
            ),
          ]),
        ),
      ],
    );
  }
}
