# Thakkirni V2 — Clean Rebuild Specification

Status: clean rebuild branch in progress. First visual implementation pass committed on this branch only; no production changes merged. Flutter tests and analysis have passed in GitHub Actions for the current validated commit; Android APK build and device review remain pending.
Branch: rebuild/v2-clean-mushaf-first

## Non-negotiable project rules
1. Rebuild the app as one coherent release, not a chain of visual or data patches.
2. Keep Flutter/Dart 3+, Clean Architecture, Riverpod, Drift/SQLite, offline-first; Arabic RTL is primary and English remains supported.
3. Separate acceptance into build/install, feature behavior, religious-text provenance/editorial approval, and real-device visual/audio acceptance. A successful APK build is not product acceptance.
4. Never invent, paraphrase, auto-correct, silently normalize, or publish Quran/hadith/adhkar text. Search normalization must never modify displayed canonical text.
5. No release APK until the complete Mushaf, source-linked religious library, real adhan playback, visual identity, and tests all pass.

## Approved visual identity — final primary direction (user confirmed 2026-11-17)
- The only approved palette: deep navy #0B1F3B, petrol blue #0F4C5C, turquoise #1F7A7A, gold #D4AF37, and warm ivory #F8F4E8. Use navy/petrol as the dominant surfaces, turquoise for selected states and accents, gold for restrained highlights and ornamental details, and ivory for reading surfaces/cards. Preserve contrast and Arabic readability across light and dark surfaces.
- Existing approved brand artwork: project/assets/svg/thakkirni_logo.svg — rounded eight-point Islamic star, illuminated mihrab, crescent, tasbih, and Arabic wordmark ذَكِّرْنِي.
- Android launcher must be generated from that exact approved artwork, not redrawn as a simplified unrelated vector. Verify adaptive and round icons on actual Android launchers.
- Brand lock: the app's external identity (launcher icon on the device home screen, adaptive icon foreground/background, round icon, and splash) and its internal identity (all screens, navigation, cards, dialogs, empty/loading/error states, and settings) must use one consistent approved navy/petrol/turquoise/gold/ivory system. These are fixed release requirements, not optional styling suggestions; do not revert to emerald or introduce a competing palette.
- Arabic RTL, readable Arabic UI type (Cairo/Noto Naskh); Quran glyphs must use the chosen verified Hafs/Madinah Quran assets, never the UI font as a substitute.
- Home: next-prayer countdown, animated golden bead strand with tappable pulsing Arabic counter and daily breakdown, 2x2 quick actions, mood companion, rotating source-attributed hadith.
- Bottom navigation must expose Home, Tasbih, Quran, Athkar, Prayers, Qibla. Calendar/settings/search remain reachable without displacing core destinations.
- Tasbih: tactile/animated beads, persistent count and goals, haptics, optional shake counting, daily progress.
- Apply the same visual language to splash, launcher, home, Quran, Athkar/Hadith, prayer/adhan, Qibla, calendar, and settings. No default Material placeholder screens.

## Visual identity implementation status (2026-11-17)
- The approved navy/petrol/turquoise/gold/ivory palette is now implemented in the central Flutter ThemeData and AppColors source.
- Existing feature color references are temporarily mapped through compatibility aliases to the new palette so screens do not retain the previous emerald colors by design.
- The existing approved SVG logo artwork has been recolored in-place to the approved palette; its emblem and Arabic wordmark structure are preserved.
- The Home screen's main header gradient and quick-action cards have received the first direct styling pass.
- This is not yet a full visual acceptance: every feature screen, modal, empty/error/loading state, splash screen, and Android launcher/adaptive icon still requires inspection and adjustment. No analyzer/test/build/device result is claimed.

## Quran / actual Mushaf acceptance contract
The user requires an actual Mushaf experience with real pages and Uthmani calligraphy, not a short sample, seven-ayah demo, or a flowing paragraph pretending to be page layout.
- All 114 surahs and 6,236 ayahs, with source-consistent 604-page mapping and 30 juz.
- Reader displays actual 604 Madinah Mushaf page layouts (page artwork or official page-specific KFGQPC rendering assets), with page navigation, zoom, surah/juz/page index, bookmarks, last position, and offline availability.
- A generic Uthmani Unicode font is not equivalent to the original Madinah page layout.
- Pick one exact target edition and preserve its page-to-verse map, text, font/rendering assets, metadata, and attribution as a single matched release. Never combine Tanzil v1.1 page boundaries with an unrelated KFGQPC font/layout.
- Preserve original files byte-for-byte; validate checksums, all 604 page assets, page sequence, page-to-ayah coverage, surah boundaries, and comparison against the selected publisher edition.
- Include a Mushaf source/about screen and reproducible source manifest. Do not mark scholar/editor review complete unless a real named reviewer has performed it.

Current source facts:
- Main has complete Tanzil Uthmani v1.1 XML and metadata bundle; sidecar declares 114 surahs, 6,236 ayahs, 604 pages, 30 juz. Manifest explicitly says review required, editor_reviewed=false, reviewer null.
- Main launches HomeShell directly; it does not invoke bundled Quran import at startup. QuranRepository.watchChapters() only exposes chapters when a source registry row is verified. Thus the XML being in assets does not mean the reader is installed or usable.
- Main has a Hafs20 CSV/font review candidate, but not 604 official page-specific Madinah Mushaf page assets.
- Tanzil terms permit verbatim use with attribution/link and prohibit changing the text. Its Uthmani text is distinct from original page artwork/layout.
- KFGQPC/Quran Foundation resources identify multiple Mushaf IDs; page maps must match the selected edition exactly.

## Hadith, Sunnah, and adhkar library
- Target is a substantial library (user previously requested around 200 hadith), but quality and traceability override hitting a number.
- Every record must include complete verified Arabic matn, narrator, original collection, exact book/hadith number or stable primary-source URL, grade and grading authority where relevant, topic, source edition, reuse terms, source checksum/version, and editorial review status.
- Keep distinct wordings as separate narrations; do not merge, paraphrase, fabricate references, or duplicate entries to inflate totals.
- Build content by source-specific audited batches. Include sources/maraji' in the UI and allow opening the exact source reference.
- Adhkar/duas need source, chapter/book reference, repetition only where evidenced, and virtue text only when sourced.
- Current main has only 6 hadith and 13 athkar across three approved JSON batches. This is far below target; UI must show actual library size, not claim completeness.
- Seed deterministically and idempotently at first launch; show visible loading/error/retry. Screen-local seeding only after opening a tab is insufficient.

## Adhan and prayer
- Main has no bundled audio in assets/audio (only .gitkeep).
- Current service imports one user-selected file for preview and schedules notifications; it does not deliver a bundled adhan or guarantee full adhan playback when app is backgrounded/terminated.
- Required: real supplied/licensed recordings, distinct selection for each prayer, preview/stop, per-prayer enable/mute, volume behavior, accurate prayer calculations/timezone, exact-alarm/notification permissions, boot rescheduling, and tested background/terminated playback on target Android devices.
- Implement native Android alarm/audio behavior where local notifications cannot play the required full recording. A notification ping is not a functioning adhan.
- State iOS behavior separately because background audio/notification constraints differ.

## Spiritual companion and home
- Current main HomeScreen does not include a spiritual companion widget; it has a greeting, prayer card, habit card, and shortcut grid.
- Companion must be visible and interactive on Home: mood check-in, encouraging responses, sourced daily hadith, and links into relevant habits. No invented religious rulings or unsupported claims.

## Technical rebuild order
1. Freeze main as clean baseline. Do not merge previous draft PR #7 into V2.
2. Inventory assets, schema/migrations, sources, and feature entry points; remove dead/demo paths only after tests prove unused.
3. Select/acquire exact official Madinah Mushaf edition and complete page assets; verify licensing, checksums, 604-page completeness, verse/page map before writing reader.
4. Build offline Quran import pipeline with a single edition manifest and integration tests for every page and verse boundary.
5. Build Hadith/Athkar source registry and source-opening UI; expand only through audited, approved batches.
6. Integrate real adhan recordings and native scheduling/playback; test foreground, background, terminated, reboot, permission denial, and mute.
7. Implement approved brand system and launcher from exact SVG; rebuild every screen as one cohesive interface.
8. Integrate companion, tasbih, prayer countdown, and six-area navigation.
9. Add unit, repository, widget, integration, asset-integrity, and Android build tests.
10. Run release acceptance on a real Android device; only then produce and label final APK.

## Release gates
- Quran: 604/604 pages render offline; 114/114 surahs; 6,236/6,236 ayahs; exact page-map coverage; font/artwork and edition matched; attribution visible; no demo fallback.
- Hadith/adhkar: every visible item has traceable source and editorial approval; counts match audited database.
- Adhan: actual audio heard at scheduled prayer time under tested device states; independent prayer settings persist.
- Brand: launcher and all screens match approved logo/palette/layout; screenshot review passes.
- Engineering: clean install, upgrade/migration, offline startup, database seeding, tests, analyze, APK build, and device smoke tests pass.
- No partial feature is described as complete.

## Primary source references
- Tanzil download and terms: https://tanzil.net/pub/download/index.php
- Tanzil Uthmani script: https://tanzil.net/docs/Uthmani
- Tanzil text verification process: https://tanzil.net/docs/tanzil_project
- Quran Foundation page layout docs: https://api-docs.quran.foundation/docs/tutorials/fonts/page-layout/
- King Fahd Complex: https://qurancomplex.gov.sa/

## Approved existing V2 foundation baseline (user explicitly approved 2026-11-17)
The user explicitly approves and adopts the following as the current V2 foundation baseline. This approval confirms the existing implementation as the starting baseline; it does not certify unfinished features as complete or production-ready.

- Flutter/Dart project foundation, Clean Architecture organization, Riverpod state management, Drift/SQLite local persistence, Arabic RTL and English localization.
- Existing feature foundations/screens for Home, Tasbih, Quran, Athkar, Prayers, Qibla, Hijri calendar, and settings.
- Existing Tasbih touch/shake counting and local persistence foundation.
- Existing Qibla bearing calculation utility and prayer-time calculation adapter foundation.
- Existing Quran text ingestion/reader scaffolding and source-integrity checks, subject to editorial approval and complete page-artwork integration before activation as the full Mushaf.
- Existing Athkar seed/content foundation, subject to completing source-backed content review.
- Existing Adhan import/preview/scheduling foundation, subject to implementing and device-testing actual full playback in foreground/background/terminated states.
- The final approved visual identity remains navy #0B1F3B, petrol #0F4C5C, turquoise #1F7A7A, gold #D4AF37, and warm ivory #F8F4E8, with the original approved logo artwork. External and internal identity must match.

Acceptance boundary: this approval does not mark the 604-page Mushaf, approximately 200 fully sourced hadith, complete adhkar library, bundled/licensed Adhan recordings, spiritual companion, six-destination navigation, original launcher/adaptive/round icon and splash, full visual QA, Flutter analysis/tests, APK build, or real-device testing as completed. These remain explicit implementation and verification gates. No APK or production-release readiness is implied.

## Additional approved product scope — mandatory V2 features (user confirmed 2026-11-17)

The following capabilities are explicitly added to the approved V2 product scope. They are required features, not optional ideas. Existing partial implementations are foundations only; each feature must meet the behavior and acceptance criteria below before it can be called complete.

### 1. Unified smart search
- Add a prominent, accessible search entry point without displacing the six primary bottom-navigation destinations.
- Search across Quran (surah/ayah and verified text), hadith, athkar/du'a, and app sections; show categorized results with clear source/reference and direct navigation.
- Work offline against the locally installed canonical content; Arabic normalization may be used for matching only and must never alter displayed Quran or canonical religious text.
- Include useful Arabic/English behavior, empty/no-results states, and tests for diacritics, hamza/alif variants, RTL, and exact source navigation.

### 2. Hadith library
- Add a dedicated browsable/searchable hadith library and daily hadith surface.
- Target approximately 200 hadith as a content goal, but publish only exact, source-verified matn with narrator, collection, hadith number/reference, grading and grading authority, source edition/link, and review status.
- Never fabricate, paraphrase, duplicate to inflate the count, or infer grading. Unreviewed candidates remain unpublished.
- Offline access, category/filter/search, source details, and editorial audit tests are required.

### 3. Hijri calendar
- Include a full Hijri calendar screen with month navigation, selected-day details, Gregorian/Hijri correspondence, and important Islamic dates.
- Make the calculation/conversion method and adjustment policy explicit; account for regional moon-sighting differences and allow a user-controlled day adjustment where appropriate.
- Connect relevant dates to fasting reminders. The current Hijri date utility/screen is a starting point, not proof that calendar accuracy and event coverage are complete.

### 4. Fasting reminders
- Provide configurable reminders for Monday/Thursday fasting and the three White Days (13th, 14th, 15th Hijri), with clear labeling that calculated dates can differ by local moon sighting.
- Allow enable/disable, reminder time, notification permission handling, timezone-safe scheduling, rescheduling after date/timezone changes and device reboot where supported.
- Do not imply a fast is obligatory; wording must remain advisory. Existing FastingReminderService is a partial foundation and requires lifecycle/device verification.

### 5. Qiyam al-Layl tracking
- Add a dedicated Qiyam al-Layl experience to record whether the user prayed, number of rak'ahs, optional duration/notes, and daily/weekly/monthly progress.
- Persist entries locally, support edit/delete, and present gentle non-judgmental progress. Do not invent religious rewards, rulings, or pressure the user with guilt-based streak messaging.
- Include privacy-conscious local storage and tests for date boundaries, edits, and summaries.

### 6. Spiritual companion
- Add an interactive spiritual companion on Home, not merely a decorative card.
- It should offer short supportive prompts, relevant shortcuts (Quran, athkar, prayer, Qiyam, fasting), a sourced daily hadith, and context-aware encouragement based on user-selected check-ins.
- All religious quotations and claims must be sourced; the companion must not issue fatwas, diagnose mental-health conditions, or claim divine judgment.

### 7. Mood / psychological state check-in
- Add an optional, private mood check-in with simple user-selected states (for example: calm, grateful, hopeful, tired, worried, sad) and optional notes.
- Offer compassionate, non-clinical supportive language and relevant user-chosen practices; never diagnose, score mental illness, or present worship as a substitute for professional mental-health care.
- Keep entries private and local by default, allow review/edit/delete, and do not expose mood data in notifications or analytics. Provide a clear skip/opt-out path and avoid streak pressure.
- If a user expresses imminent self-harm or danger, the app must direct them to immediate human/emergency support rather than relying on spiritual prompts.

### Acceptance gates for this added scope
- Search returns correct categorized local results with exact references and no mutation of canonical text.
- Hadith items pass source and grading audit individually; release count reflects only approved records.
- Hijri dates and fasting reminders are timezone-aware, configurable, and tested against documented regional assumptions.
- Qiyam entries persist and aggregate correctly across day/week/month boundaries.
- Companion and mood check-in are interactive, optional, privacy-conscious, accessible, and free of unsupported religious/clinical claims.
- These additions must be integrated with the approved navy/petrol/turquoise/gold/ivory identity and Arabic RTL/English support.

## Implementation trace — feature integration pass (2026-11-17)
This section records code changes made after the scope approval. It is an implementation log, not a claim of tested/release-ready acceptance.

- Search: added `project/lib/features/search/presentation/search_screen.dart`. It queries local Quran ayah searchText, approved hadith Arabic text, and approved athkar Arabic text. It is reachable from the top app-bar search action. Current limitation: literal substring matching only; no Arabic normalization, result deep-links, English/transliteration search, or automated search tests yet.
- Qiyam: added `project/lib/features/qiyam/presentation/qiyam_screen.dart`, using the existing `NightPrayerLogs` table to save today's Qiyam and Witr rak'ah counts. Reachable from the app-bar action and Home shortcut. Current limitation: one daily record only; no duration/notes, historical edit browsing, weekly/monthly summaries, or dedicated tests yet.
- Mood check-in: added `project/lib/features/home/presentation/mood_checkin_card.dart` to Home. Optional mood choice is stored locally using SharedPreferences and can be cleared. Current limitation: only the latest selection is stored (not a dated history); local preferences are not encrypted; no notes or dedicated tests yet.
- Navigation: updated `home_shell.dart` to expose six primary destinations (Home, Tasbih, Quran, Athkar, Prayers, Qibla) and separate app-bar access to Search, Qiyam, and Settings. Hijri calendar remains reachable from the Home shortcut.
- Fasting: existing `FastingReminderCard` is already mounted in `prayers_screen.dart`; existing service schedules Monday/Thursday and estimated White Days. It remains subject to exact alarm permission, timezone/reboot behavior and real-device notification testing.
- Hijri calendar: existing screen and arithmetic conversion remain an explicitly approximate day view, not a full month grid or authoritative local moon-sighting calendar.
- Hadith: existing Athkar screen includes hadith tabs and reads only approved database rows; existing seed batches remain small. No new hadith text was fabricated or added in this pass.

Engineering verification status:
- Updated the theme widget assertion to check the approved navy and ivory palette.
- Added a Drift `Value` import to the Qiyam screen.
- GitHub Actions run `44160031133` completed successfully on commit `16819c6b48c1be4571e048ea279d09a10bf5f242`: Flutter dependency resolution, Drift code generation, `flutter test`, and `flutter analyze --no-fatal-infos` all passed.
- The Android debug APK workflow was updated on this branch to trigger on pushes to `rebuild/v2-clean-mushaf-first`; the new run must still prove APK compilation and artifact upload.
- No real-device checks have been performed. The feature code and workflow changes remain on the rebuild branch only; no merge to `main` and no APK release approval.


## Full repository and content audit — 2026-11-17

Scope inspected on `rebuild/v2-clean-mushaf-first`: recursive repository tree, app entry point, database/provider wiring, Quran repository/bundle/reader/providers, all three approved religious-content JSON batches and their seeder, Home/navigation, mood, Qiyam, calendar, fasting reminders, and existing Quran/widget tests. This is a code and asset audit; no physical-device inspection is implied.

### Blocking findings — do not mark complete
- **Quran bootstrap is not wired:** `main.dart` starts `HomeShell` directly; `database_provider.dart` only constructs Drift; no call to `AthkarContentSeed.install` or `QuranRepository.installBundledTanzilQuran` exists in the inspected startup path. Therefore bundled Quran/athkar JSON files do not become usable merely because they are packaged.
- **Quran source gate is correctly closed:** Tanzil Uthmani v1.1 manifest states `editor_reviewed=false`, `reviewer=null`, and review required before activation. Do not bypass this with a fake reviewer or by marking the registry row verified.
- **Hafs 20 is not ready for activation:** archive audit confirms 6,236-row structural CSV and font codepoint coverage, but publisher byte identity, CSV redistribution terms, full codepoint comparison against the exact official release, glyph shaping/visual proofing, exact official matching 604-page/15-line mapping, and named qualified editorial review remain unverified. The community KFGQPC v18 map is not an acceptable substitute for v20.
- **Current Quran reader is not a page-faithful Madinah Mushaf:** it lays out whole-ayah text in a scroll/page-view UI and does not render the official 604 page images or validated page-specific line positions. The existing cross-edition comparison audit has 25 differing page starts between Tanzil metadata and the community v18 map; these are not proof of errors, but they prohibit mixing editions.
- **Religious content volume:** the three source-checked batches contain 6 hadith and 13 athkar/duas total. They are small excerpts, not a complete hadith/dua library. Never inflate the count or claim 200 hadith.
- **Seeder invocation:** `AthkarContentSeed` is implemented idempotently, but the inspected application startup/providers do not invoke it. Hadith/athkar screens filter for approved rows, so a clean install may show empty categories.
- **Qiyam:** current screen saves today's two counts only; no historical browse/edit, notes/duration, weekly/monthly aggregation or test coverage.
- **Mood:** one latest choice in SharedPreferences only; no dated history or notes; local preference storage is not encrypted.
- **Hijri calendar:** approximate day-by-day arithmetic display, not month grid/event calendar or local moon-sighting authority.
- **Fasting reminders:** weekly/white-day toggles exist, but reminder time is fixed at 8 PM; no user-configurable time. Device reboot/timezone/permission lifecycle needs device tests.
- **Home/prayer:** prayer card remains a location-required placeholder (`--:--`); no live next-prayer countdown in this screen.
- **Navigation:** six primary destinations are present, but calendar/search/Qiyam/settings are secondary stack indices; validate accessibility/back navigation and screen layout at phone/tablet/text-scale sizes.
- **UI QA:** current automated widget test checks only brand text/theme colors, not full screen states, overflow, RTL, dialogs, accessibility, or navigation. Real screenshots/device QA are outstanding.

### Android build pipeline correction
- First Android workflow attempt `44160921888` failed before compilation because its custom plugin-cache mutation/check could not verify `file_picker` API 36; it did not reach Drift generation, tests, analyzer, or APK build.
- Removed the brittle plugin-cache mutation step rather than patching package-cache source files. A fresh Android build workflow run is required to validate the corrected pipeline.
- Flutter unit/widget tests and analyzer passed in separate workflow run `44160031133` on commit `16819c6b48c1be4571e048ea279d09a10bf5f242`; that success does not include an Android APK build.

### Integration decision
Do not silently activate an unreviewed Quran source or unverified religious text. Next implementation must: (1) select and obtain the exact official Mushaf edition plus its matching page assets/map and reuse terms; (2) complete reproducible checksums, all-page/ayah coverage, text and visual comparisons, and named qualified review; (3) wire deterministic first-run local content bootstrap with visible loading/error/retry and tests; (4) audit every published hadith/dua record's exact wording, narrator, reference, grade/authority, license and reviewer; (5) build out the incomplete features and test all screens. Keep all work on this rebuild branch; do not merge to main or label an APK production-ready before release gates pass.


### Sahih Muslim full-book source registration — 2026-11-17
- Added `project/assets/data/sahih_muslim_source_manifest.json` on this branch.
- Pinned candidate Arabic source: `fawazahmed0/hadith-api`, ref `1`, `editions/ara-muslim.min.json`, upstream Git blob SHA-1 `aa40fefc6bd7d5f6f030e23502abd3acc4babacb`, declared file size 8,329,204 bytes. Upstream repository license is Unlicense; attribution is retained.
- This is a source registration, **not yet the full-book integration**. The actual 8.3 MB payload has not been imported into the app, parsed, hashed locally, or checked record-by-record. The manifest deliberately sets `is_publishable=false` and `is_scholarly_reviewed=false`.
- Do not conflate upstream repository licensing with scholarly verification. Edition numbering/counts differ across digital catalogs; the app must pin one edition and preserve its identifiers, book/chapter structure, and direct references.
- Release gate: retrieve exact pinned payload; verify blob and SHA-256; audit all records, duplicates, empty text and chapter boundaries; compare against the same named reference edition; add offline import/search/pagination/idempotency/corruption tests; obtain named human editorial review before any “scholarly reviewed” label.
