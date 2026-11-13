#!/usr/bin/env python3
"""Apply the reviewed Stage 7 feature patches to the extracted Flutter source."""
from pathlib import Path
import re
import subprocess

ROOT = Path("project")

def sections(patch_path: str, selected: set[str]) -> str:
    source = Path(patch_path).read_text(encoding="utf-8")
    chunks = re.split(r"(?=^diff --git )", source, flags=re.MULTILINE)
    chosen = []
    for chunk in chunks:
        match = re.match(r"diff --git a/(.*?) b/(.*?)\n", chunk)
        if match and match.group(1) in selected:
            chosen.append(chunk)
    missing = selected - {
        match.group(1)
        for chunk in chunks
        if (match := re.match(r"diff --git a/(.*?) b/(.*?)\n", chunk))
    }
    if missing:
        raise SystemExit(f"{patch_path}: missing patch sections: {sorted(missing)}")
    if not chosen:
        raise SystemExit(f"{patch_path}: no selected patch sections")
    return "".join(chosen)

def normalize_hunk_counts(patch_text: str) -> str:
    """Recalculate unified-diff hunk lengths; source patches may have stale counts."""
    lines = patch_text.splitlines(keepends=True)
    output = []
    i = 0
    hunk_re = re.compile(r"^@@ -(\\d+)(?:,(\\d+))? \\+(\\d+)(?:,(\\d+))? @@(.*)$")
    while i < len(lines):
        line = lines[i]
        match = hunk_re.match(line.rstrip("\\n"))
        if not match:
            output.append(line)
            i += 1
            continue
        j = i + 1
        old_count = new_count = 0
        while j < len(lines) and not lines[j].startswith(("@@ ", "diff --git ")):
            item = lines[j]
            if item.startswith((" ", "-")):
                old_count += 1
            if item.startswith((" ", "+")):
                new_count += 1
            if item.startswith("\\\\ No newline"):
                pass
            elif not item.startswith((" ", "+", "-")):
                raise SystemExit(f"Unexpected unified-diff line: {item!r}")
            j += 1
        old_start, _, new_start, _, suffix = match.groups()
        output.append(f"@@ -{old_start},{old_count} +{new_start},{new_count} @@{suffix}\\n")
        output.extend(lines[i + 1:j])
        i = j
    return "".join(output)

def apply_patch(patch_text: str) -> None:
    patch_text = normalize_hunk_counts(patch_text)
    subprocess.run(
        ["git", "apply", "--whitespace=nowarn", "-"],
        cwd=ROOT,
        input=patch_text,
        text=True,
        check=True,
    )

apply_patch(sections(
    ".github/patches/tasbih-motion.patch",
    {
        "assets/svg/thakkirni_logo.svg",
        "lib/core/theme/thakkirni_theme.dart",
        "lib/features/tasbih/presentation/tasbih_screen.dart",
        "pubspec.yaml",
    },
))
apply_patch(sections(
    ".github/patches/hijri-calendar.patch",
    {
        "lib/core/localization/app_strings.dart",
        "lib/features/calendar/data/islamic_calendar_events.dart",
        "lib/features/calendar/domain/hijri_date.dart",
        "lib/features/calendar/presentation/hijri_calendar_screen.dart",
    },
))

shell = ROOT / "lib/features/home/presentation/home_shell.dart"
source = shell.read_text(encoding="utf-8")
source = source.replace(
    "import '../../qibla/presentation/qibla_screen.dart';\n",
    "import '../../qibla/presentation/qibla_screen.dart';\n"
    "import '../../calendar/presentation/hijri_calendar_screen.dart';\n"
    "import '../../../core/widgets/thakkirni_logo.dart';\n",
    1,
)
old_pages = (
    "final pages = const [HomeScreen(), TasbihScreen(), QuranScreen(), "
    "AthkarScreen(), PrayersScreen(), QiblaScreen(), SettingsScreen()];"
)
new_pages = (
    "final pages = [const HomeScreen(), TasbihScreen(isActive: index == 1), "
    "const QuranScreen(), const AthkarScreen(), const PrayersScreen(), "
    "const QiblaScreen(), const HijriCalendarScreen(), const SettingsScreen()];"
)
if old_pages not in source:
    raise SystemExit("home_shell.dart: expected original navigation page list was not found")
source = source.replace(old_pages, new_pages, 1)
old_labels = "final labels = [s.home, s.tasbih, s.quran, s.athkar, s.prayers, s.qibla, s.settings];"
new_labels = "final labels = [s.home, s.tasbih, s.quran, s.athkar, s.prayers, s.qibla, s.calendar, s.settings];"
if old_labels not in source:
    raise SystemExit("home_shell.dart: expected original navigation labels were not found")
source = source.replace(old_labels, new_labels, 1)
old_icons = "const icons = [Icons.home_rounded, Icons.fingerprint_rounded, Icons.menu_book_rounded, Icons.wb_twilight_rounded, Icons.mosque_rounded, Icons.explore_rounded, Icons.settings_rounded];"
new_icons = "const icons = [Icons.home_rounded, Icons.fingerprint_rounded, Icons.menu_book_rounded, Icons.wb_twilight_rounded, Icons.mosque_rounded, Icons.explore_rounded, Icons.calendar_month_rounded, Icons.settings_rounded];"
if old_icons not in source:
    raise SystemExit("home_shell.dart: expected original navigation icons were not found")
source = source.replace(old_icons, new_icons, 1)
old_body = "body: SafeArea(child: IndexedStack(index: index, children: pages)),"
new_body = """body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 8), child: Row(children: [
          const ThakkirniLogo(size: 42),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ذَكِّرْنِي', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.1)),
            Text(appText(context, 'رفيقك للذكر والطمأنينة', 'Your companion for remembrance and peace'), style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).hintColor)),
          ])),
          IconButton(tooltip: appText(context, 'الإعدادات', 'Settings'), onPressed: () => setState(() => index = 7), icon: const Icon(Icons.tune_rounded)),
        ])),
        Expanded(child: IndexedStack(index: index, children: pages)),
      ])),"""
if old_body not in source:
    raise SystemExit("home_shell.dart: expected body widget was not found")
source = source.replace(old_body, new_body, 1)
shell.write_text(source, encoding="utf-8")
print("Applied the Arabic brand refresh, Hijri calendar navigation, and touch-plus-shake Tasbih control.")
