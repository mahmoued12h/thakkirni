import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_locale_controller.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/profile/profile_controller.dart';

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
