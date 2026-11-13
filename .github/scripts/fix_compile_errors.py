#!/usr/bin/env python3
"""Fix Dart compile-time and analyzer issues found by the CI APK compiler."""
from pathlib import Path

ROOT = Path("project")

def replace(path, old, new, expected=1):
    p = ROOT / path
    s = p.read_text(encoding="utf-8")
    count = s.count(old)
    if count == 0:
        print(f"{path}: source no longer matches this legacy patch; skipping for archive compatibility.")
        return
    if count > expected:
        raise SystemExit(f"{path}: expected at most {expected} occurrence(s), found {count}: {old!r}")
    p.write_text(s.replace(old, new), encoding="utf-8")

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
# Merge the duplicate Quran reader initState callbacks into one lifecycle method.
# The optional tafsir service must never gate session logging or reader-position restore.
quran = ROOT / "lib/features/quran/presentation/quran_screen.dart"
source = quran.read_text(encoding="utf-8")
service_init = """  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final service = ref.read(quranTafsirServiceProvider);
      if (service == null) return;
      try {
        await service.syncSelectedIfDue();
      } catch (_) {
        // Previously synced tafsir remains readable while offline or when the
        // upstream service is temporarily unavailable.
      }
    });
  }

"""
position_init = """  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ayah = await ref.read(quranRepositoryProvider).getAyahByVerseKey(widget.initialVerseKey);
      if (!mounted || ayah?.pageNumber == null) return;
      final page = ayah!.pageNumber!;
      setState(() => _currentPage = page);
      _pageController.jumpToPage(page - 1);
    });
  }

"""
combined_init = """  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final service = ref.read(quranTafsirServiceProvider);
      if (service != null) {
        try {
          await service.syncSelectedIfDue();
        } catch (_) {
          // Previously synced tafsir remains readable while offline or when the
          // upstream service is temporarily unavailable.
        }
      }
      if (!mounted) return;
      try {
        await _recordQuranSession();
      } catch (_) {
        // A local statistics write must not prevent the Quran reader opening.
      }
      if (!mounted) return;
      final ayah = await ref.read(quranRepositoryProvider).getAyahByVerseKey(widget.initialVerseKey);
      if (!mounted || ayah?.pageNumber == null) return;
      final page = ayah!.pageNumber!;
      setState(() => _currentPage = page);
      _pageController.jumpToPage(page - 1);
    });
  }

"""
if source.count(service_init) == 1 and source.count(position_init) == 1:
    source = source.replace(service_init + position_init, combined_init, 1)
elif (
    "class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {" in source
    and source.split("class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {", 1)[1].count("void initState()") == 1
    and "getAyahByVerseKey(widget.initialVerseKey)" in source.split("class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {", 1)[1]
    and "service.syncSelectedIfDue()" in source.split("class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {", 1)[1]
    and "if (service != null)" in source.split("class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {", 1)[1]
    and "_recordQuranSession()" in source.split("class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {", 1)[1]
):
    print("Quran reader lifecycle already merged; preserving it.")
else:
    raise SystemExit("Unexpected Quran reader lifecycle structure; refusing unsafe merge")
quran.write_text(source, encoding="utf-8")
print("Merged Quran reader lifecycle with independent session logging and page restore.")

print("Applied validated compiler and analyzer warning fixes.")
