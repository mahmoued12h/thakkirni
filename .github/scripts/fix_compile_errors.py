#!/usr/bin/env python3
"""Fix Dart compile-time and analyzer issues found by the CI APK compiler."""
from pathlib import Path

ROOT = Path("project")

def replace(path, old, new, expected=1):
    p = ROOT / path
    s = p.read_text(encoding="utf-8")
    count = s.count(old)
    if count == 0:
        if new in s:
            print(f"{path}: target change is already present; skipping.")
            return
        raise SystemExit(f"{path}: expected {expected} occurrence(s), found 0: {old!r}")
    if count != expected:
        raise SystemExit(f"{path}: expected {expected} occurrence(s), found {count}: {old!r}")
    p.write_text(s.replace(old, new, 1), encoding="utf-8")

replace("lib/features/tasbih/presentation/tasbih_controller.dart",
        "  const TasbihState({this.phrase = defaultDhikrPhrases.first, this.count = 0, this.milestone = 0});",
        "  TasbihState({DhikrPhrase? phrase, this.count = 0, this.milestone = 0})\n      : phrase = phrase ?? defaultDhikrPhrases[0];")
replace("lib/features/tasbih/presentation/tasbih_controller.dart",
        "super(const TasbihState())", "super(TasbihState())")
replace("lib/features/prayers/presentation/prayers_screen.dart", "segments: const [", "segments: [")
replace("lib/features/home/presentation/home_screen.dart",
        "children: const [\n        Text(appText(context, 'حديث اليوم', 'Hadith of the day')",
        "children: [\n        Text(appText(context, 'حديث اليوم', 'Hadith of the day')")
replace("lib/features/home/presentation/home_screen.dart",
        "const Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [",
        "Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [")
replace("lib/features/quran/data/quran_repository.dart", "            chapterNumber: chapter.number,",
        "            chapterNumber: Value(chapter.number),")
replace("lib/features/quran/data/quran_repository.dart", "            id: ayah.id,",
        "            id: Value(ayah.id),")
replace("lib/features/quran/data/quran_repository.dart", "            text: entry.text,",
        "            tafsirContent: entry.text,")
replace("lib/features/quran/data/quran_repository.dart",
        "${entry.entryId}\\t${entry.verseKey}\\t${entry.tafsirId}\\t${entry.tafsirContent}",
        "${entry.entryId}\\t${entry.verseKey}\\t${entry.tafsirId}\\t${entry.text}")
replace("lib/features/quran/data/quran_repository.dart", "${entry.text.value}",
        "${entry.tafsirContent.value}")
replace("lib/features/home/presentation/home_screen.dart", r"\${greeting()}",
        r"${greeting()}", expected=2)
replace("lib/core/database/app_database.dart",
        "TextColumn get tafsirContent => text().named('text')();  TextColumn get sourceId",
        "TextColumn get tafsirContent => text().named('text')();\n  TextColumn get sourceId")
replace("lib/features/athkar/data/athkar_content_seed.dart", "import 'package:drift/drift.dart';\n", "")
replace("lib/features/home/presentation/home_shell.dart", "import '../../../core/theme/thakkirni_theme.dart';\n", "")
replace("lib/features/prayers/presentation/adhan_settings_card.dart", "import '../data/prayer_calculation_service.dart';\n", "")
replace("lib/features/quran/data/quran_content_sync_service.dart", "import 'package:drift/drift.dart';\n", "")
replace("lib/features/quran/data/quran_tafsir_service.dart", "import 'package:drift/drift.dart';\n", "")
replace("lib/main.dart", "import 'core/database/database_provider.dart';\n", "")
replace("lib/features/prayers/data/adhan_audio_service.dart",
        "      for (var prayerIndex = 0; prayerIndex < _prayerCount; prayerIndex++) {\n"
        "        final prayer = _prayers[prayerIndex];\n"
        "        final id = _idBase + dayOffset * 10 + prayerIndex * 2;\n"
        "        await _notifications.cancel(id);",
        "      for (var prayerIndex = 0; prayerIndex < _prayerCount; prayerIndex++) {\n"
        "        final id = _idBase + dayOffset * 10 + prayerIndex * 2;\n"
        "        await _notifications.cancel(id);")
print("Applied validated compiler and analyzer warning fixes.")
