# ذَكِّرْنِي — Thakkirni

An Arabic RTL, offline-first Flutter foundation for an Islamic daily companion.

## Architecture

- **Presentation:** Flutter screens and Riverpod state.
- **Domain:** Dhikr entities and calculation rules.
- **Data:** Drift/SQLite local persistence; service adapters are isolated by feature.
- **Offline-first:** local data is the source of truth. Network sync should update cached content, never block core flows.

## Included in this starter

- Light/dark emerald + gold theme and custom SVG brand mark.
- Seven navigable feature screens (home, tasbih, Quran, athkar, prayers, Qibla, and an explicitly approximate Hijri date view).
- Tasbih counting by touch and accelerometer shake, enabled only while the Tasbih tab is active and the app is resumed.
- Drift schema for tasbih logs, athkar progress, bookmarks and settings.
- Persisted daily tasbih increments and live daily log stream.
- Khatmah page calculator UI.
- Great-circle Qibla bearing utility and heading wraparound helper.
- Offline prayer calculation adapter boundary using `adhan_dart`.
- Android/iOS permission-description starting points.

## Canonical source

The Flutter package is stored directly in this repository root (`lib/`, `assets/`, `test/`, and `pubspec.yaml`). CI must build this source tree directly; do not extract or mutate a second project archive during the build.

## Setup

Use the current stable Flutter SDK with Dart 3. Run:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter run
```

Drift's generated `app_database.g.dart` is intentionally generated locally by build_runner and is not checked in.

## Important production completion gates

This repository is a working architectural starter, **not a fully verified store-release build**. The following need to be completed and device-tested before production:

1. **Quran content:** run the Tanzil Uthmani ingestion tool, validate the complete 114-surah / 6,236-ayah dataset and page/juz metadata, then obtain named editorial approval before enabling the Mushaf.
2. **Tafsir and audio:** deploy the authenticated Quran Foundation proxy, test Content Sync refresh and attribution, and verify local user-imported recitation files. Do not cache QF audio recordings or bundle copyrighted tafsir/audio without permission.
3. **Prayer times:** verify `adhan_dart` API against the resolved package version, add location acquisition, method/madhab preferences, Hijri conversion and AlAdhan reconciliation tests across representative cities and daylight-saving transitions.
4. **Notifications/audio:** implement notification channels, exact-alarm permission flow, Android boot rescheduling, iOS notification limits, per-prayer audio selection, file URI persistence, playback lifecycle and preview. A notification cannot guarantee arbitrary full-length Adhan playback on both platforms; validate platform behavior and user settings.
5. **Qibla sensors:** fuse magnetometer/heading with GPS, handle sensor availability and calibration accuracy, test interference, and only show lock confirmation when sensor accuracy is reliable and circular angular error is <= 2 degrees.
6. **Authentic Athkar/Hadith:** import source-attributed data, preserve references and grading, and obtain review from a qualified editor. The current home hadith is an illustrative commonly cited narration; verify exact wording/reference against the selected edition before release.
7. **Security/privacy:** add a privacy policy, consent flows, data export/delete, secure API credential handling, crash reporting policy and no-location mode.
8. **QA:** add unit/widget/integration tests, golden RTL tests, accessibility, localization, migration tests and physical-device tests on current Android and iOS versions.

## Notes

- No API secret is embedded in this repository.
- Location is not requested automatically; ask in context when the user opens prayer or Qibla features.
- Sunrise is not a prayer; it is shown as a daily solar event. Sunset is represented by Maghrib timing where appropriate, but should be separately calculated if the UI needs a distinct astronomical sunset field.
- The UI uses Arabic numerals only where explicitly formatted; add a shared numeral formatter before release.

## Prayer engine — implementation pass 1

- Added explicit, user-triggered location permission and GPS acquisition through `geolocator`.
- Added on-device Egyptian General Authority of Survey calculations through `adhan_dart`, with Shafi'i/Hanafi Asr selection.
- Added six-event schedule (Fajr, sunrise, Dhuhr, Asr, Maghrib, Isha), next-prayer countdown, and Arabic time formatting.
- Added a unit test for the event ordering and Cairo-coordinate calculation path.
- Removed unused iOS always-location and background-audio declarations; the app only requests foreground location for this stage.

Validation is still pending on a machine with Flutter installed. Run `flutter pub get`, `dart run build_runner build --delete-conflicting-outputs`, `flutter test`, and `flutter analyze` before device testing. The `adhan_dart` API and UTC-to-device-local conversion are based on its published package documentation.

## Stage 2 — Prayer notifications and adhan recording preview

This stage adds:

- Per-prayer enable/disable preferences for Fajr, Dhuhr, Asr, Maghrib, and Isha.
- Optional 15-minute pre-prayer reminders.
- Local-time scheduling for the next three days (30 possible notifications, below iOS's 64 pending-notification limit).
- Exact-alarm permission request on Android.
- Import of one shared MP3/WAV/M4A recording into app-private storage and in-app preview with `just_audio`.
- Android boot/package-update notification receivers.

### Important audio-platform limitation

The scheduled notifications currently use the operating system's normal notification sound. The imported recording is stored and can be previewed inside the app; it is **not yet automatically played as a full-length adhan when the app is terminated**. iOS custom notification sounds are limited by the operating system (up to 30 seconds). Full-length scheduled adhan playback therefore needs a separate native Android alarm/foreground-audio implementation, while iOS needs a platform-compliant notification strategy. Do not advertise full adhan playback as completed until those native implementations have been added and tested on physical devices.

### Android setup notes

`flutter_local_notifications` 18.x requires the scheduled-notification receivers and exact-alarm permission included in `AndroidManifest.xml`. Confirm `compileSdk` is at least 34. Review the package's Android desugaring requirements against the actual Gradle/Android Gradle Plugin versions generated by `flutter create` before building a release.

### Generate missing Flutter platform scaffolding

This source bundle contains the application source and selected platform configuration files, but not a complete generated Gradle/Xcode project. In the project directory, run:

```bash
flutter create --platforms=android,ios .
```

Then re-apply/verify the Android manifest and iOS Info.plist settings in this README, run `flutter pub get`, and build on physical Android and iOS devices.


## Stage 3 — Quran reader foundation and content integrity registry

Implemented in this pass:

- Drift schema v6 includes local surah metadata, Uthmani ayah text, Arabic-normalized search index, Content Sync-managed tafsir ranges, content source registry, saved reading position, and user-imported offline recitation files.
- Quran bundle importer requires exactly 114 unique chapters and 6,236 unique ayahs, contiguous chapter/ayah numbering, per-surah verse counts, raw/canonical SHA-256 fingerprints, and a named editorial reviewer before the Quran is marked `verified` and made publishable.
- The raw Tanzil XML asset is retained unchanged; each decoded ayah text value is preserved exactly in the display column, while diacritic-insensitive normalization is stored only in a separate search column.
- Reader UI supports surah navigation, adjustable text size, bookmarks, saved reading position, and a 604-page khatmah calculator.
- A Quran Foundation gateway adapter calls an application-owned backend proxy. The mobile app intentionally does not contain OAuth client secrets. Offline tafsir is maintained with Content Sync tokens, snapshots, and incremental mutations, and is only accepted when its verse ranges map to the verified local Mushaf.

### Quran Foundation integration security

The current Quran Foundation Content API requires authenticated requests with `x-auth-token` and `x-client-id`. Its current quickstart explicitly says mobile/frontend clients must call an application backend and must not embed a `client_secret`. Pre-live data is limited to Al-Fatihah and Al-Baqarah; full Quran data requires approved production access. See:

- https://api-docs.quran.foundation/docs/quickstart/
- https://api-docs.quran.foundation/docs/quickstart/first-api-call/
- https://api-docs.quran.foundation/docs/content_apis_versioned/4.0.0/content-apis/

The Flutter app therefore contains the proxy adapter and ingestion tool, but **does not ship a fabricated or partial Quran dataset**. The importer records a local acquisition fingerprint over the exact downloaded Tanzil XML and a canonical hash over ayahs sorted by global ID (`id<TAB>surah:ayah<TAB>exact Uthmani text`, joined by newlines). These hashes detect accidental changes; they are not publisher signatures. A qualified reviewer must approve the exact release before the complete offline Mushaf can be activated. Tafsir text is obtained through Quran Foundation Content Sync and remains subject to its terms.

### Validation status

This environment does not contain Flutter/Dart executables, so `flutter pub get`, Drift code generation, `flutter test`, and `flutter analyze` could not be run here. On a Flutter machine run:

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter analyze
```

Drift's generated `app_database.g.dart` must be regenerated because the schema is now version 6.

## Stage 4 — Quran ingestion, tafsir Content Sync, and recitation playback

### Quran text ingestion (Tanzil)

The app now includes a source-preserving ingestion path for Tanzil Uthmani XML:

```bash
python3 tools/fetch_tanzil_quran.py
```

The script downloads the official Tanzil Uthmani XML and Quran metadata XML, retains the raw XML without editing it, validates 114 surahs / 6,236 ayahs and the per-surah Kufan counts, and emits a sidecar manifest containing both the raw XML SHA-256 and a canonical ayah-text SHA-256. It writes:

- `assets/data/tanzil_uthmani_v1_1.xml`
- `assets/data/tanzil_quran_metadata.xml`
- `assets/data/tanzil_manifest.json`
- `assets/data/TANZIL_NOTICE.txt`

The app parser preserves each XML ayah `text` value exactly. It verifies both the raw XML digest and the canonical verse digest before importing into Drift. The manifest defaults to `editor_reviewed=false`; a named qualified reviewer must review the complete source and explicitly approve the manifest before the app marks the Mushaf publishable. Do not edit the Quran text or alter its marks. Tanzil's license permits verbatim copying and distribution, requires attribution and a link to Tanzil, and prohibits changing the text. See `assets/data/TANZIL_NOTICE.txt` and https://tanzil.net/docs/Text_License.

The raw Quran files are not present in this generated ZIP because this execution environment has no outbound network access. Run the command above in a network-enabled development environment, inspect the generated manifest, and have a qualified Quran reviewer review the exact release. Only after that review, set `editor_reviewed` to `true` and `reviewer` to the reviewer's name in `tanzil_manifest.json`; do not edit the XML text. Then rebuild the app with the data assets included. This flag is an editorial approval gate, not something to toggle merely to bypass validation.

### Tafsir and recitations

- Added Quran Foundation tafsir-resource discovery and resource-level Content Sync snapshots for offline tafsir.
- Added Quran Foundation Content Sync bootstrap, pagination, snapshot replacement, incremental row mutations, resource deletion, and persisted sync tokens. Tafsir offline copies are obtained only through Content Sync (not regular tafsir API responses), and are refreshed at least every seven days when connectivity permits.
- Added chapter-reciter discovery and Quran Foundation online chapter streaming. QF audio recordings are not copied into persistent app storage; users can import audio files they have rights to use (MP3/WAV/M4A/AAC/OGG) for offline playback.
- User-imported audio is checked for a recognized audio container signature before being made available offline.
- Added a Drift schema v6 table for user-imported offline recitations.

### Quran Foundation backend proxy

A Node 18+ backend proxy is included at `backend/quran-foundation-proxy/`. It performs OAuth2 Client Credentials on the server, caches the access token, attaches `x-auth-token` and `x-client-id`, and retries one upstream 401. The mobile app receives only the proxy URL:

```bash
flutter run --dart-define=QURAN_BACKEND_URL=https://your-proxy.example.com
```

Never place `QF_CLIENT_SECRET` in Flutter, app assets, or source control. The pre-live API is limited to Al-Fatihah and Al-Baqarah; complete online Quran content requires production access approved by Quran Foundation. Configure `QF_SCOPES` to match the exact scopes granted in Developer Console, including `content.sync.read` for offline resources. Quran Foundation requires Content Sync for supported offline resources and a refresh at least every seven days when connectivity permits; see its [Developer Terms](https://api-docs.quran.foundation/legal/developer-terms/) and [Content Sync guide](https://api-docs.quran.foundation/docs/tutorials/content-sync/getting-started/). See `backend/quran-foundation-proxy/README.md`.

### Validation status

- Node proxy syntax check: passed (`node --check`).
- Tanzil XML structural validator tests: passed (synthetic complete-count fixture and invalid-count rejection).
- Pubspec YAML parse: passed.
- Flutter/Dart tests and analyzer: not run because Flutter and Dart SDKs are not installed in this execution environment. Run `flutter pub get`, `dart run build_runner build --delete-conflicting-outputs`, `flutter test`, and `flutter analyze` on a Flutter development machine.

Additional Stage 4 details:

- The Tanzil metadata parser assigns Madani Mushaf page (604) and juz (30) boundaries to each imported ayah; the reader displays the page/juz location.
- The recitation panel lists user-imported local audio files and can play them without a configured backend or internet connection. Quran Foundation recitations are streamed online.
- The khatmah calculator now estimates pages per day and pages after each of the five prayers.

## Stage 5 — Athkar, Dua and Hadith foundation

This stage adds Drift tables for the curated athkar catalogue and hadith catalogue, an idempotent local seed installer, source registry records with SHA-256 hashes, daily progress persistence, decrement counters, share actions, and a tabbed Arabic UI for morning, evening, dua and hadith sections.

**Important content integrity rule:** the small built-in set is development seed content. Each entry is visibly marked `pending_editorial_review`; it is not represented as finally approved. The dua section intentionally remains empty until its texts and sources are reviewed. See `docs/CONTENT_INTEGRITY_AND_REVIEW.md` and `assets/data/ATHKAR_CONTENT_REVIEW.json`.

Database schema version: **7**. Generate Drift code after extracting the project:

```bash
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter analyze
```

Sunnah.com API access requires an API key and provides only a portion of its corpus; the project does not scrape or bulk-copy its website. Keep credentials on a backend and check redistribution terms before bundling any external corpus.

## Stage 6 — Tasbih & Spiritual Companion

See `STAGE6_NOTES.md` for implementation notes, schema v9 migration, content references, and build commands.


## دعم اللغتين العربية والإنجليزية
- يدعم التطبيق العربية والإنجليزية مع تغيير اتجاه الواجهة تلقائيًا (RTL/LTR).
- يمكن تغيير اللغة من تبويب «الإعدادات / Settings».
- يُحفظ اختيار اللغة محليًا على الجهاز باستخدام SharedPreferences.
- اسم التطبيق «ذَكِّرْنِي» وهوية المحتوى الإسلامي تبقى ثابتة في اللغتين.


## Release readiness and approval gate

The repository is not approved for public/store release merely because its assets or Android build workflow exist. Before release, complete the evidence checks documented in `docs/CONTENT_INTEGRITY_AND_REVIEW.md` and the following items:

- Obtain a qualified human review of the complete bundled Quran text, its exact Uthmani rendering, and page/juz metadata. Record the real reviewer, qualification, and date in the manifest only after the review is actually completed.
- Compare every exact Arabic dua, dhikr, and hadith payload shown by the app against its cited source and edition. A generic reviewer label or source URL is not a named editorial sign-off.
- Verify prayer calculations, Qibla sensor behavior, notifications/audio behavior, database migrations, offline use, RTL/LTR, accessibility, privacy/security, and performance on physical Android devices.
- Run the Flutter dependency resolution, Drift code generation, tests, analyzer, and a signed release build in CI or on a configured Flutter machine; retain the build logs and artifact checksum.

**Do not change Quran or hadith approval flags to make a build pass.** A passing automated or structural check is not a substitute for qualified religious-content review, and a debug APK is not a production release.

## Release acceptance register

The auditable release gates, current evidence snapshot, reviewer sign-off format, and final approval rules are maintained in [`docs/RELEASE_ACCEPTANCE_CHECKLIST.md`](../docs/RELEASE_ACCEPTANCE_CHECKLIST.md). The register is authoritative for release status. Do not mark Quran, hadith, or athkar content approved without a qualified human review of the exact shipped payload and its digest.
