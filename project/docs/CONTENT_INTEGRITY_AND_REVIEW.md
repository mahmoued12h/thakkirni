# Thakkirni — Athkar & Hadith Content Review

## Release gate

The bundled records in this stage are **development seed data only**. Their source references are recorded, but every record remains `pending_editorial_review`. The UI displays that state. Do not change it to an approved/verified state merely because a website displays the same narration.

Before public release, a qualified reviewer must:

1. Compare the complete Arabic text, including diacritics and punctuation, with the selected printed edition or an authorized digital edition.
2. Confirm the narrator, source collection, hadith number, and any quoted excerpt boundaries.
3. Confirm the stated count and the time category (morning/evening) against the narration itself.
4. Record the reviewer identity, edition/printing details, review date, and any notes in `ContentSourceRegistry`.
5. Recompute the SHA-256 digest after the exact approved text is frozen.
6. Only then set the record's verification state to the project's approved value and publish the content manifest.

## Seed records in this stage

- Sayyid al-Istighfar: Sahih al-Bukhari 6306; displayed in morning and evening categories.
- `Subhan Allah wa bihamdihi` 100 times on morning and evening: Sahih Muslim 2692.
- Two phrases beloved to the Most Merciful: Sahih al-Bukhari 6406 and Sahih Muslim 2694.
- Excerpt `الصلاة على وقتها`: Sahih al-Bukhari 527 and Sahih Muslim 85.

The references were checked against the source pages during implementation. This is not a substitute for an edition-level scholarly review of the bundled Arabic text.

## API and licensing constraints

Sunnah.com states that its API requires an API key, exposes only a portion of its data, and that the offline dump is not currently available. Do not scrape the site or bundle whole collections from it. Use its API only under its published access terms and only for data returned to the authorized account. Record redistribution/licensing permission separately before bundling any third-party dataset.

## Local persistence

- `AthkarCatalog`: approved or pending dhikr text, category, target count, source reference and status.
- `HadithCatalog`: excerpt, narrator, collection reference, grade and status.
- `AthkarProgress`: per-device daily remaining count keyed by item ID and local date.
- `ContentSourceRegistry`: source URL, edition, license note, SHA-256, retrieval/review dates, reviewer and status.
