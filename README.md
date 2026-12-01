# ذَكِّرْنِي — Thakkirni

Arabic RTL, offline-first Flutter Islamic daily companion.

The complete Stage 7 source archive will be added to this repository next. See the project archive for Flutter source, feature modules, tests, and platform configuration.

## Local setup

1. Extract the project archive.
2. Install the stable Flutter SDK.
3. Run `flutter pub get`.
4. Run `dart run build_runner build --delete-conflicting-outputs`.
5. Run `flutter test` and `flutter analyze`.
6. Run `flutter create --platforms=android,ios .` if platform scaffolding is missing, then review platform permissions before building.

This is a development foundation, not yet a verified production/store release. Review the full README in the Stage 7 archive for content, audio, prayer, location, privacy, and QA completion gates.

## License

Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada (محمود محمد ابراهيم حماده)

GPL-3.0-or-later for original code, docs and branding (see `LICENSE`). Third-party assets keep their own licenses (see `THIRD_PARTY_NOTICES.md`).
