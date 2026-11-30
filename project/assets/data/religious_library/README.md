# Religious library data

This directory contains offline-first source data for the Thakkirni religious library.

## Current batch

- `quranic_duas_v1.json`: 15 Quranic supplication excerpts with surah/ayah references.
- Status is intentionally `content_review_pending`. The data is not yet wired into the UI and must not be shown as a complete or scholar-approved library.
- Before release, compare every Arabic string byte-for-byte against the pinned Quran text bundle already used by the app. Some entries are excerpts from longer ayahs; the source reference identifies the complete ayah.

## Next required batches

1. Daily adhkar (morning/evening, sleep, waking, prayer, home, travel, food, distress and illness), each with source, repetition count where established, and grading where relevant.
2. Hadith library with exact Arabic matn, narrator, collection, book/chapter, hadith number, grading and source edition.
3. A parser/repository and app screens for categories, search, favourites, copy/share and offline access.
4. Automated schema/source checks plus qualified editorial review. Never promote pending content to approved based on packaging or checksum alone.
