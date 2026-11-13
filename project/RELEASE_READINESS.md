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
