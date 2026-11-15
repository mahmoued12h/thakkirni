# Thakkirni — repair baseline status

The canonical Flutter source tree is at the project root. The build must use these files directly, not an extracted and text-patched archive.

## Implemented in this repair pass

- Restored the Hijri calendar destination in the main navigation and added Arabic/English labels.
- Added a Gregorian-to-tabular-Hijri date view with an explicit approximation warning. It is not an authority for moon sighting or religious observance dates.
- Implemented touch and accelerometer-shake Tasbih counting. Sensor listening is active only while the Tasbih tab is selected and the app is resumed; events are debounced.
- Added focused calendar conversion tests for known Ramadan dates.
- Confirmed all relative Dart imports resolve within the source tree.

## Verified in this environment

- Python source-policy tests: `python3 -m pytest -q tools/tests` — 8 passed.
- 38 Dart source files; all relative imports resolve.
- 6 Dart test files are present, including 3 new Hijri-calendar tests.
- Source archive integrity check passes.

## Not verified

Flutter/Dart SDK is unavailable in this environment, and network access to fetch it is unavailable. Therefore `flutter pub get`, Drift code generation, `flutter analyze`, `flutter test`, Android APK build, iOS build, and physical-device sensor tests have not been run. Do not describe this baseline as a verified APK or production release.

## Release gates that remain

- Run dependency resolution and code generation with the pinned Flutter toolchain; commit the resolved lockfile.
- Run analyzer, unit/widget/integration tests, and debug/release Android builds.
- Test shake thresholds and false-positive rates on physical devices; confirm the accelerometer stream behaves on supported Android/iOS versions.
- Validate prayer calculations and notification behavior on devices.
- Validate Qibla sensor calibration and accuracy.
- Obtain qualified editorial review for Quran and athkar content. Do not change approval flags in `assets/data/tanzil_manifest.json` or `assets/data/ATHKAR_CONTENT_REVIEW.json` without documented review.
- Complete privacy, consent, export/delete, accessibility, migration, and store compliance checks.


## Qur'an source migration — QCF V2 / Quran Foundation (owner-approved 2026-11-15)

The project owner explicitly approved **QCF V2 (Mushaf ID 1, 604-page Madinah layout)** as the target Quran source/layout, replacing the previous pending King Fahd package choice. This is a source-selection decision only; no production corpus has yet been imported or independently verified.

Implementation contract:
- Sync `quran_core:1` for canonical verse text and navigation boundaries, and `mushafs:1` for QCF V2 metadata, page mappings, and positioned words.
- Use Quran Foundation Content Sync as the only permitted offline-copy path for resources available through that API. Persist sync state per canonical resource filter, apply snapshots/mutations transactionally, and sync at least every 7 days when connectivity permits.
- Use `code_v2` with the compatible QCF V2 font for pixel-accurate page rendering. Content Sync snapshots do not include font files or Mushaf page images.
- Keep OAuth credentials server-side. Production access, exact approved scopes, font asset conditions, attribution, and Developer Terms must be verified before release.
- Do not use Tanzil page metadata with QCF V2. Keep Tanzil as legacy reference only.
- Verify 114 surahs, 6,236 verses, 604 pages, page/line placement, full word coverage, font rendering, and update/sync behavior. Record hashes for acquired snapshots and font assets where applicable; then obtain qualified review of the exact integrated edition.

Previous decision superseded:

## Qur'an source migration — King Fahd Complex (historical decision, superseded 2026-11-15)

The project owner selected the King Fahd Glorious Qur'an Printing Complex developer platform as the primary source for the Hafs 'an Asim Qur'an text:
https://qurancomplex.gov.sa/quran-dev/

The official platform lists developer data in XML, JSON, SQL, CSV, Excel, HTML5 and TXT formats. It documents verse-level Uthmanic Unicode text and metadata. The separate digital Madinah Mushaf page-artwork collection is vector/AI artwork; it is not interchangeable with the verse-level database.

**Migration status: selected, acquisition pending.** The official platform was reviewed, but the archive download could not be retrieved in this execution environment. No King Fahd data has been added to the app yet, and no full corpus comparison has been run. The existing Tanzil package remains legacy-only and must not be represented as King Fahd content.

Before activation:
- Download and retain the exact official Hafs developer package and its readme/license.
- Verify official published hash(es), package version, 114 surahs, 6,236 ayahs, per-surah counts, ordered unique keys, exact Uthmanic text, and supplied page/juz/line metadata.
- Add parser and fixture tests for the actual official package format; compare every ayah against the acquired package and preserve an audit report.
- Validate font rendering and representative page/ayah display on Android and offline.
- Obtain qualified editorial sign-off for the exact imported edition. Do not set any Quran review flag to approved/verified until that sign-off is recorded.

The King Fahd platform's published package metadata and checksums are source evidence, not a claim that Thakkirni itself has passed independent review or received institutional endorsement.
