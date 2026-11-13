# Hafs 20 source, licence and Mushaf-layout review

Review date: 2026-11-14
Repository: `mahmoued12h/thakkirni`
Incoming archive: `Hafs_20.zip`

## Executive decision

The archive is now attributable to the QuranEnc documentation, which explicitly identifies this exact package name and its three files as KFGQPC Uthmanic Hafs v20. The TTF contains an embedded KFGQPC EULA that permits free use, copying and distribution of the font software, subject to restrictions. This is materially stronger provenance than was available in the initial archive-only review.

**Do not yet activate the CSV as the app's Quran source or represent it as the 604-page Madinah Mushaf.** QuranEnc's documentation states that the text is paired with this font and has 6,236 ayah rows, but does not publish a cryptographic digest for the archive or a clear separate redistribution licence for the CSV. The package contains no 604-page/15-line mapping or page images. The official KFGQPC developer portal explicitly distinguishes the smart-device Hafs Unicode font (ayah-level rendering, not a full page facsimile) from datasets that include page and line fields.

## 1. Source identity and package description

Primary package documentation:
- QuranEnc API, English: https://quranenc.com/en/home/api
- QuranEnc API, Arabic: https://quranenc.com/ar/home/api

The documentation says `Hafs_20.zip` contains:
- `Hafs_20.ttf`: Uthmanic Hafs v20 TTF for desktop/mobile apps.
- `Hafs_20.woff2`: WOFF2 web font.
- `Quran_text.csv`: matching Uthmanic Hafs text, one row per ayah, 6,236 rows, columns `id`, `sura`, `aya`, `uthmani`.

It warns that older/newer font versions may not render this text correctly and recommends using the paired font and text together.

The archive supplied in this project has exactly those three filenames, matching sizes and SHA-256 fingerprints recorded in `hafs_20_import_audit.json`. This establishes consistency with the documented package structure, **not** byte-for-byte identity with a freshly downloaded publisher archive (QuranEnc does not publish a package checksum in the cited docs).

## 2. Font licence inspection

The TTF's embedded OpenType name-table records 0 and 13 were inspected directly. They identify KFGQPC, copyright 2010, ISBN 978-603-8010-15-0, accession 1430/7278, and include the EULA.

The embedded EULA expressly grants, free of cost, rights to **Use, Copy, Distribute** the font software. It prohibits selling, modifying, altering, translating, reverse engineering, decompiling, disassembling, reproducing, or attempting to discover source code. It also supplies the font "AS IS" and disclaims warranties.

Practical decision:
- The supplied TTF **and WOFF2** both contain the same KFGQPC EULA in their embedded OpenType name tables. Both formats carry the same machine-readable permission to use, copy and distribute the font software, subject to the stated restrictions. The WOFF2 is the website format; it is not needed by the Android app.
- Preserve both font files byte-for-byte; do not subset, modify, translate, reverse engineer or repackage their font data.
- A verbatim copy of the embedded EULA is preserved in `HAFS_20_FONT_EULA.txt`.
- Font rendering/glyph coverage still needs visual testing with the exact CSV strings on supported Android devices.

Font owner source: https://fonts.qurancomplex.gov.sa/

## 3. Official KFGQPC developer source and important distinction

Official KFGQPC developer platform:
https://qurancomplex.gov.sa/quran-dev/

The portal describes a Unicode Uthmanic Hafs font/data package for smart devices and explicitly says this smart-device font is intended for displaying individual ayahs (for example search results and tafsir), **not** for displaying an entire page identical to the Madinah Mushaf.

The portal's developer-data description lists fields including:
- `page` (page number)
- `line_start` and `line_end` (ayah line boundaries)
- `aya_text_unicode`
- `aya_text_emlaey`
- surah and ayah identifiers and juz.

The official portal describes its own separate Unicode Uthmanic Hafs developer package and a publisher checksum. The supplied `Hafs_20.ttf` has a different SHA-256 from that portal package's published fingerprint, so these are **not demonstrated to be the same release**. The portal's checksum must not be used to validate the QuranEnc v20 font.

Official Madinah Mushaf digital-copy usage terms:
https://dm.qurancomplex.gov.sa/rights/

Those terms permit free use of the described digital Madinah Mushaf copy across personal, government, private/institutional, print, media, website and software uses, subject to stated exceptions. Those terms apply to the copy described on that page; they should not be assumed to automatically settle every right for every separately distributed file in the incoming archive.

## 4. Page mapping and visual facsimile

The incoming ZIP has only a font pair and a verse CSV. It has no:
- 604-page image/PDF/page artwork,
- 15-line page layout data,
- verse-to-page map,
- line start/end coordinates or layout instructions.

Therefore it cannot recreate the Madinah Mushaf page layout by itself. A font used to render ayahs in flowing text is not a page facsimile.

For the exact Madinah page layout, acquire the matching page data/assets from an official KFGQPC source or a documented provider, retain its edition/version and usage terms, and verify its page/line mapping. Do not infer page positions by applying generic 604-page metadata: the Quran Foundation documentation explains that page assignments differ by Mushaf type and layout:
https://api-docs.quran.com/docs/tutorials/fonts/page-layout/

## 5. Incoming archive structural audit

The following results were verified locally for the supplied archive:
- 6,236 data rows.
- 114 surahs.
- IDs run sequentially from 1 to 6,236.
- No empty ayah text fields.
- No duplicate (sura, aya) keys.
- CSV headers: `id`, `sura`, `aya`, `uthmani`.
- TTF has 608 mapped Unicode code points in its best cmap (this is not proof that every needed Quranic sequence renders correctly).

SHA-256:
- TTF: `27a0727ef2f644da13b5b254befb85a7f3539d095a94caaceea2079cf5d7be5a`
- WOFF2: `678895d64d7633016ab299e3f59ea0df52270b160aa6bf1211dd1ac6b32b5337`
- CSV: `b8a49f903ade78a444c918d584f26ca184b5446720419a1d80b71a29573b3310`

## 6. Remaining release blockers

1. Obtain a publisher-backed checksum or independently download the exact QuranEnc archive and compare all three files byte-for-byte.
2. Obtain explicit CSV redistribution terms, or use the official KFGQPC developer dataset whose usage terms cover the intended app use.
3. Perform exact verse-by-verse comparison against the chosen authoritative Hafs edition. Counts and sequential IDs are not a text-integrity test.
4. Acquire a verified page/line mapping for the exact target Madinah Mushaf edition if the product requirement is page-accurate rendering.
5. Render all Quranic text with the paired TTF and inspect glyph coverage, ligatures, diacritics, punctuation, line wrapping and edge cases on Android.
6. Complete named editorial review by a qualified reviewer; record reviewer identity, scope, date and approval evidence. No reviewer has been invented or marked as having approved this archive.


## 7. Page/line mapping candidate added (review-only)

A KFGQPC developer-data mirror was located at:
https://github.com/thetruetruth/quran-data-kfgqpc
Its README identifies the upstream source as the King Fahd Glorious Quran Printing Complex developer portal (https://qurancomplex.gov.sa/en/techquran/dev/). The repository explicitly distinguishes "Hafs smart" (verse-level rendering, not a page facsimile) from "Hafs" developer data.

The mirror's `hafs/data/hafsData_v18.csv` includes `page`, `line_start`, and `line_end` alongside surah/ayah keys. A structural audit of the retrieved CSV found:
- 6,236 records and 6,236 unique verse keys.
- All 604 page numbers present, with no missing page.
- Line boundaries stay within 1–15 and every line_end is greater than or equal to line_start.
- No invalid records under those structural rules.

A review-only mapping artifact was added at:
`assets/data/kfgqpc_hafs_v18_page_line_map_review_candidate.json`
It contains verse-key/page/line metadata only, not Quran text. Its provenance is explicitly marked as a community-maintained mirror, not a direct publisher download. A regression test checks coverage and ensures this provenance is not misrepresented:
`tools/tests/test_kfgqpc_page_line_map.py`

**Important version distinction:** this mapping is from KFGQPC Hafs v18 developer data, while the user-supplied package is QuranEnc Hafs v20. Similar naming and matching 6,236 verse keys do not prove that the v18 page layout is the correct page layout for the v20 text/font combination. The map remains a candidate pending direct publisher confirmation and visual comparison against the target 604-page Madinah Mushaf.

## 8. Text comparison status

The incoming v20 CSV was structurally audited. A small set of sample ayahs was inspected against the KFGQPC v18 mirror, but a complete byte/code-point comparison of all 6,236 ayahs has **not** been completed. No claim of exact text identity is made. The two packages also represent different release versions (v18 vs v20); differences may be intentional and require publisher release notes or authoritative review.

## Updated integration decision

The app still must not switch its Quran text or claim a page-perfect Madinah Mushaf rendering. The new page/line map is a useful, structurally valid review candidate, not yet publisher-authenticated for this exact v20 bundle. Keep the existing release gate closed pending direct-source verification, full verse comparison, device rendering QA, page-by-page visual review, CSV redistribution confirmation, and named editorial approval.

## Final integration status

`Hafs_20` is **source-attributed and both font files' embedded licences are inspected**, but the text's redistribution basis, byte-level publisher verification, authoritative verse comparison, page layout, rendering QA and editorial approval are incomplete. Keep the app's Quran publish gate closed. Do not replace the existing Tanzil content, and do not describe this archive as the complete Madinah page layout.
