#!/usr/bin/env python3
from pathlib import Path
root = Path("project")
profile = root / "lib/core/profile/profile_controller.dart"
profile.parent.mkdir(parents=True, exist_ok=True)
profile.write_text("""import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final profileNameProvider =
    StateNotifierProvider<ProfileNameController, String?>(
  (ref) => ProfileNameController()..load(),
);

class ProfileNameController extends StateNotifier<String?> {
  ProfileNameController() : super(null);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('profile_name')?.trim();
    state = (saved == null || saved.isEmpty) ? null : saved;
  }

  Future<void> setName(String? value) async {
    final normalized = value?.trim();
    final prefs = await SharedPreferences.getInstance();
    if (normalized == null || normalized.isEmpty) {
      await prefs.remove('profile_name');
      state = null;
    } else {
      await prefs.setString('profile_name', normalized);
      state = normalized;
    }
  }
}
""", encoding="utf-8")

home = root / "lib/features/home/presentation/home_screen.dart"
s = home.read_text(encoding="utf-8")
s = s.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport 'package:flutter_riverpod/flutter_riverpod.dart';\nimport '../../../core/profile/profile_controller.dart';", 1)
s = s.replace("class HomeScreen extends StatelessWidget {", "class HomeScreen extends ConsumerWidget {", 1)
home_end = s.index("class _PrayerCard")
home_part, rest = s[:home_end], s[home_end:]
home_part = home_part.replace(
    "  Widget build(BuildContext context) {",
    "  Widget build(BuildContext context, WidgetRef ref) {",
    1,
)
if "final profileName = ref.watch(profileNameProvider);" not in home_part:
    home_part = home_part.replace(
        "  Widget build(BuildContext context, WidgetRef ref) {\\n    final theme = Theme.of(context);",
        "  Widget build(BuildContext context, WidgetRef ref) {\\n    final theme = Theme.of(context);\\n    final profileName = ref.watch(profileNameProvider);",
        1,
    )
s = home_part + rest
old = "Text(greeting(), style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: AppColors.emerald)),"
new = """Text(
            profileName == null
                ? greeting()
                : (Localizations.localeOf(context).languageCode == 'ar'
                    ? 'أهلًا يا $profileName، \${greeting()}'
                    : 'Welcome, $profileName. \${greeting()}'),
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: AppColors.emerald),
          ),"""
if s.count(old) == 1:
    s = s.replace(old, new, 1)
elif "profileName == null" in s and "Welcome, $profileName" in s:
    print("Home profile greeting is already present; skipping.")
else:
    raise SystemExit(f"home greeting anchor expected once or already patched, found {s.count(old)}")
home.write_text(s, encoding="utf-8")

# Earlier executions duplicated these imports; keep one copy in each edited file.
for edited_path in (home,):
    lines = edited_path.read_text(encoding="utf-8").splitlines(keepends=True)
    seen = set()
    cleaned = []
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("import ") and stripped.endswith(";"):
            if stripped in seen:
                continue
            seen.add(stripped)
        cleaned.append(line)
    edited_path.write_text("".join(cleaned), encoding="utf-8")

settings = root / "lib/features/home/presentation/settings_screen.dart"
s = settings.read_text(encoding="utf-8")
s = s.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport '../../../core/profile/profile_controller.dart';", 1)
s = s.replace("    final locale = ref.watch(appLocaleProvider);", "    final locale = ref.watch(appLocaleProvider);\n    final profileName = ref.watch(profileNameProvider);", 1)
anchor = """        const SizedBox(height: 8),
        Text(strings.chooseLanguage,"""
insert = """        const SizedBox(height: 8),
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
        Text(strings.chooseLanguage,"""
if s.count(anchor) == 1:
    s = s.replace(anchor, insert, 1)
elif "'Your name'" in s or '"Your name"' in s:
    print("Profile name setting is already present; skipping.")
else:
    raise SystemExit(f"settings insertion anchor expected once or already patched, found {s.count(anchor)}")
# Normalize duplicate imports and declarations left by earlier non-idempotent runs.
lines = s.splitlines(keepends=True)
seen_imports = set()
normalized = []
for line in lines:
    stripped = line.strip()
    if stripped.startswith("import ") and stripped.endswith(";"):
        if stripped in seen_imports:
            continue
        seen_imports.add(stripped)
    normalized.append(line)
s = "".join(normalized)

profile_declaration = "    final profileName = ref.watch(profileNameProvider);"
while s.count(profile_declaration) > 1:
    pos = s.find(profile_declaration, s.find(profile_declaration) + len(profile_declaration))
    s = s[:pos] + s[pos + len(profile_declaration):]

# The settings card may have been inserted more than once by prior CI runs.
while s.count(insert) > 1:
    first = s.find(insert)
    second = s.find(insert, first + len(insert))
    s = s[:second] + s[second + len(insert):]

settings.write_text(s, encoding="utf-8")
print("Added locally persisted user profile name, editable from Settings, and personalized home greeting; duplicate imports/declarations/cards normalized.")
