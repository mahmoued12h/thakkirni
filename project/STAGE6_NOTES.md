# Thakkirni Stage 6 — Tasbih & Spiritual Companion

## Implemented
- Custom Dhikr phrases persisted in Drift (`custom_dhikr_phrases`, schema v9).
- User-selectable targets: 33, 99, 100, 1000.
- Add/delete custom phrase flow; deleting a phrase does not delete historical logs.
- Tasbih tap and swipe increments with tactile feedback; stronger feedback at target completion and light feedback every 33 counts.
- Decorative golden bead strand with an active bead indicator.
- Daily log summary and per-phrase progress visualization.
- Mood-based spiritual companion with Quran references and a linked recommended dhikr action.

## Content integrity
Quranic excerpts include surah and ayah references. The two Prophetic supplication quotations are attributed to Sahih al-Bukhari 6369. The interface displays references and does not assert that an individual recommendation is a religious ruling. Editorial verification against the selected Arabic edition remains required before public release.

## Database migration
Schema version: 9. Existing databases are upgraded by creating `custom_dhikr_phrases` and `tasbih_session_states`; prior tables and history are retained. Active loop counts restore for the current date.

## Build
Run:
```bash
dart run build_runner build --delete-conflicting-outputs
flutter test
flutter analyze
```
The generated Drift file `app_database.g.dart` must be regenerated after the schema update.
