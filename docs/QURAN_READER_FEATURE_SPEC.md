# Quran Reader — adopted feature specification

**Status:** Approved product scope, implementation not implied  
**Reference app:** Quran Madina — مصحف المدينة, King Fahd Glorious Qur'an Printing Complex  
**Project edition:** Hafs 'an Asim; the reference app's published feature description identifies the Madinah Mushaf in Hafs narration.

This document adopts the reference application's useful reading, study, memorization, and accessibility features as product requirements for Thakkirni. It does not copy its code, artwork, proprietary page images, audio, or other assets. Quran content remains governed by `docs/RELIGIOUS_SOURCES_POLICY.md` and the King Fahd source-migration gate.

## Product principles

- Arabic-first interface, right-to-left layout, and consistent Thakkirni visual identity.
- Offline-first for the Mushaf text/page assets and any tafsir/audio explicitly downloaded with documented rights.
- The selected riwayah and edition must be visible in content metadata. The default target is Hafs 'an Asim.
- Every audio segment, tafsir passage, and word explanation must map to stable surah/ayah identifiers from the exact installed Quran edition.
- Never generate, paraphrase, or silently normalize Quranic text. Search normalization is a separate index and must never replace display text.
- Keep optional study controls out of the reading surface until requested; avoid clutter and accidental taps.
- Feature approval in this specification is not evidence that the feature has been implemented, tested, licensed, or editorially approved.

## Adopted features and delivery priorities

### P0 — Core reader and navigation

1. **Mushaf display:** high-resolution page rendering; portrait and landscape layouts; optional two-page spread in landscape on sufficiently wide screens; page-fit options; pinch zoom up to a practical device-tested limit; page navigation remains usable while zoomed.
2. **Page navigation:** horizontal/vertical swipe or drag; direct page entry; jump to a surah and ayah; preserve current reading position across app restarts.
3. **Indexes:** interactive indexes for surah, juz, page, bookmarks, and (where data is verified) hizb/quarter.
4. **Reading marks:** clearly distinguish juz, hizb, quarter, and sajdah markers using accessible margin annotations that do not obscure the ayat.
5. **Surah information:** surah name, ayah count, Makki/Madani classification, revelation order, and naming explanation only when backed by a traceable source. Treat reasons for naming as explanatory metadata, not Quran text.
6. **Bookmarks:** multiple verse-level bookmarks, custom colors, optional user notes, and a separate last-reading-position bookmark. Persist locally.
7. **Search:** search exact ayah text, words, and partial words; preserve Uthmani text in results; use a separate normalized search index; retain search results while navigating.
8. **Reading appearance:** manual night mode and optional system-theme synchronization; user-selectable page/text/annotation/selection colors with reset-to-default; readable text-weight/ink controls where supported by the chosen rendering method.
9. **Responsive controls:** sliding/overlay panels appear on demand; all primary functions work in portrait and landscape; accessible labels and large touch targets.

### P1 — Study, tafsir, and memorization

1. **Tafsir with active ayah tracking:** show the tafsir passage associated with the currently selected ayah and keep the selected ayah synchronized while navigating. Each passage must carry author/work/edition/source references and qualified editorial status.
2. **Word meanings:** show explanations for uncommon Quranic vocabulary alongside tafsir; optional color highlighting must be user-controllable and must not alter the Quranic glyphs or marks. Every entry requires a named lexicon/source and exact verse/word mapping.
3. **Audio recitation:** offer a catalog of reciters and verse-synchronized playback. Download for offline use only when distribution/storage rights permit; show reciter and recording source/attribution. Do not bundle or cache third-party recordings without permission.
4. **Spoken tafsir:** optional audio explanation linked to the selected ayah, separately attributed and downloadable only when licensed. Never autoplay by default.
5. **Memorization ranges:** select a verse range, show its boundaries clearly, and copy the selected range as a single action.
6. **Repeat engine:** repeat ayah, page, surah, juz, or custom range; set repeat count; configure what happens after the final repetition (stop, continue to next ayah/range, or restart selection); show progress and provide stop/pause controls.
7. **Favorites:** save favorite ayat with custom color and optional private note; distinguish favorites from reading bookmarks.
8. **Copy/share:** copy a single ayah, a selected range, or a tafsir passage. Preserve verse references and include attribution for tafsir. User-initiated sharing only.
9. **Session cues:** optional end-of-repeat alert and optional page-turn sound, both disabled/muted by user preference and off by default if they risk disturbing others.

### P2 — Optional reading aids

1. **Timed auto-page-turn:** selectable interval, start/pause/stop, and a persistent visible indicator that automatic movement is active.
2. **Auto-scroll with page-turn:** optional speed control and immediate pause on tap; test carefully with zoom and accessibility settings.
3. **Page frame options:** simple or decorative border, with a restrained default consistent with Thakkirni branding.
4. **Page background treatment:** optional crop/background treatment around the Quran page, without cropping any Quran text or marginal markers.
5. **Two-page spread and landscape page-fill controls:** expose only on devices where the layout is readable; preserve one-page mode as the default on phones.

## Safety, source, and data requirements

- The reference app is a feature reference, not an asset source. Do not scrape or reuse its page images, font files, audio recordings, tafsir, or artwork without explicit permission and license verification.
- The project's primary Quran data source remains the King Fahd Complex's official Hafs developer package, once acquired and validated. Existing Tanzil assets remain legacy comparison material only.
- The Mushaf must remain unavailable for public reading until the official package, full corpus, metadata, rendering, and qualified editorial review gates are complete.
- Tafsir and word meanings are separate content types from Quran text. Keep source, author, work, edition, exact location, license/permission, retrieval date, reviewer, and review status.
- Audio manifests must include reciter, riwayah, source, recording edition, rights/permission, surah/ayah boundaries, file checksum, and download state.
- Offline downloads need storage estimates, selective download (by surah/reciter/resource), integrity checks, and a clear delete-download action. Never download large audio collections without explicit user action.
- Search indexes, bookmarks, notes, favorites, and reading position must work locally. User notes are personal content and must not be sent to a server without explicit consent.
- Do not infer or expose religious user behavior analytics. Keep optional analytics off unless separately consented and privacy-reviewed.

## Acceptance criteria

- Quran text and page/ayah mapping are derived from one exact, validated edition; no mixing of riwayat or editions.
- All navigation and bookmarks resolve to the correct surah/ayah/page after app restart.
- Search returns correct matches for exact Uthmani text and normalized query variants without changing displayed text.
- Audio highlighting follows the correct ayah boundaries; repeat ranges stop/continue exactly as configured.
- Tafsir/word meaning panels always identify their sources and never display unreviewed or unmapped passages.
- Offline tests pass with network disabled for all downloaded content and core reader controls.
- Portrait, landscape, zoom, screen readers, large text, dark mode, and RTL behavior pass device tests.
- No copyrighted external assets are bundled or cached without documented permission.
- Each feature is marked implemented only after automated tests and device QA; religious content remains pending until qualified editorial review is recorded.

## Source reference

The official App Store and Google Play listings describe the reference application's features, including high-resolution Hafs Madinah Mushaf display, indexes, bookmarks, search, night mode, tafsir, uncommon-word meanings, recitation, verse/range repetition, spoken tafsir, auto-page-turn, and auto-scroll:
- https://apps.apple.com/us/app/quran-madina-%D9%85%D8%B5%D8%AD%D9%81-%D8%A7%D9%84%D9%85%D8%AF%D9%8A%D9%86%D8%A9/id1616321992
- https://play.google.com/store/apps/details?id=sa.QuranComplex.QuranHafs

This is a product requirements document based on the published feature descriptions, not a claim of affiliation, certification, or endorsement by the King Fahd Complex.
