# Thakkirni — Religious Review Decision (2026-11-15)

Branch: `work/requirements-baseline-2026-11`

## Decision in brief

- **Hadith collection: NOT finally approved for public release.** The current seed contains 6 hadith records, not the owner's requested ~200. The six cited records have been source-page checked as described below, but this is not a formal scholarly ijazah or qualified editorial sign-off. The app payload, edition-specific transcription, and redistribution rights still require final review.
- **Qur'an/Mushaf: NOT approved or ready for activation.** The repository's current manifest identifies Tanzil Uthmani v1.1, explicitly `editor_reviewed:false`, with no named reviewer. The owner-selected King Fahd Complex source has not yet been acquired into the app. The current page boundaries are Tanzil metadata, not proven King Fahd edition metadata.
- **No institutional endorsement is claimed** by Al-Azhar, King Fahd Complex, Sunnah.com, IslamHouse, or any named scholar.

## Hadith source-page audit

Checked against the cited public Arabic source pages on 2026-11-15:

| Current seed reference | Source-page finding | Disposition |
|---|---|---|
| Bukhari 6306 | Arabic text, Shaddad ibn Aws, and day/night virtue are present. The seed text uses `عَلَيَّ`; the displayed source has `عَلَىَّ` orthographic rendering. Confirm exact chosen edition/orthography in final editorial pass. | Reference checked; not formally approved |
| Muslim 2692 | Explicitly states morning and evening 100 times; Abu Hurairah. | Reference checked; not formally approved |
| Abu Dawud 5074 | Narrator Abdullah ibn Umar; page displays the Uthman route wording `عَوْرَاتِي وَآمِنْ رَوْعَاتِي`; graded Sahih by Al-Albani on page. Preserve variant and attribution. | Reference checked; not formally approved |
| Abu Dawud 5068 | Morning and evening wordings both displayed; Abu Hurairah; graded Sahih by Al-Albani on page. | Reference checked; not formally approved |
| Abu Dawud 5090 | Abu Bakrah; source page identifies the health supplication and the additional refuge wording in Abbas's version; page displays Hasan in chain (Al-Albani). Do not combine variant additions without marking the route. | Reference checked; route/variant note required |
| Bukhari 6406 | Abu Hurairah; source wording order: `سُبْحَانَ اللَّهِ الْعَظِيمِ، سُبْحَانَ اللَّهِ وَبِحَمْدِهِ`. | Reference checked; not formally approved |
| Muslim 2694 | Abu Hurairah; source order is `سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ`. This source-specific order differs from Bukhari 6406 and must not be normalized. | Reference checked; not formally approved |
| Bukhari 527 | Page title identifies Abdullah; chain says Abu Amr al-Shaybani heard from “the owner of this house” and points to Abdullah's house. Keep the edition's displayed narrator label and chain note. | Reference checked; narrator note retained |
| Bukhari 168 | Aisha; wording and right-side preference match. | Reference checked; not formally approved |
| Muslim 253b | Aisha; siwak on entering the house. | Reference checked; not formally approved |
| Bukhari 6234 | Abu Hurairah; greeting order wording matches. | Reference checked; not formally approved |

There are six hadith rows in the current three batch files: Bukhari 6406, Muslim 2694, Bukhari 527, Bukhari 168, Muslim 253b, Bukhari 6234. The other checked references above are used by dhikr/dua records, not additional hadith catalogue rows. Do not report the seed as having 11 hadiths.

### Rights and attribution
- A source citation is not a blanket redistribution license for a bulk offline collection.
- Sunnah.com source pages can be used for reference checking. Before bundling a collection or dataset, obtain and retain the exact applicable license/permission for the material and the permitted scope.
- The IslamHouse page for Hisn al-Muslim provides access to the work, but the repository does not contain clear proof that the specific edition/excerpts may be repackaged in this app. Obtain permission or establish applicable reuse terms.
- SHA-256 values copied across unrelated source records are not source signatures. Hash only the exact frozen files/payloads actually acquired and retain acquisition provenance.

## Mushaf source and implementation audit

### Current app state
- `assets/data/tanzil_manifest.json` identifies Tanzil Uthmani v1.1, with 114 surahs, 6,236 ayahs, 604-page metadata and 30 juz.
- The manifest explicitly says `editor_reviewed:false` and `reviewer:null`.
- The current page-boundary map is identified as Tanzil Quran metadata 1.0 and is only compatible with that Tanzil text bundle.
- The app's current reader is not evidence of a fully verified, page-faithful 604-page King Fahd Mushaf.
- The previously selected King Fahd developer source has not yet been acquired into the app, according to `RELEASE_READINESS.md`.

### Official source findings
- The King Fahd Complex developer platform documents Hafs Uthmanic Unicode data in XML/JSON/SQL/CSV and other formats, with verse text and metadata. It explicitly states that the smart-device font/data is for verse-level display and is **not intended to reproduce a complete Madinah Mushaf page layout**.
- The Complex's usage-rights page states that its complete digital Madinah Mushaf is available for free use in personal, institutional, software, internet and other non-commercial/commercial contexts as specified on that page. Preserve the exact downloaded package and its accompanying terms.
- The Complex also documents a particular Madinah Mushaf edition and its scientific review process. Do not infer that any third-party mirror or a Tanzil text plus unrelated page map is that exact edition.
- Al-Azhar's published description of its Mushaf Review Committee explains multi-stage review of text, rasm, ضبط/tashkeel, verse numbering, page sequencing and final signed review. A repository audit cannot substitute for that institutional process.

### Required completion before activation
1. Acquire the exact official King Fahd Hafs package selected for the app, including text, font, metadata and any page-artwork package required by the desired page-faithful display.
2. Retain the official README/license/version, retrieval date, exact archive and computed SHA-256.
3. Import the text and metadata from the same edition only; do not mix Tanzil text with King Fahd page maps or community mirrors.
4. Verify 114 surahs, 6,236 ayahs, exact per-surah counts, unique ordered keys, text, rasm, diacritics, waqf signs, verse numbering, and all page/juz/hizb/rubʿ boundaries.
5. If the app promises the 604-page Madinah Mushaf, use the official matching page assets/layout and compare every page; verse-level Unicode text alone does not prove page fidelity.
6. Obtain and record a named qualified Qur'an/rasm reviewer sign-off for the exact release package.
7. Only then set the manifest's editorial approval fields and enable the Mushaf.

## Final release status

- Current 6 hadith records: source-reference checked; **pending qualified editorial sign-off and rights clearance**.
- Current 13 dhikr/dua records: source-reference checked in part; **pending exact payload review, rights clearance, and qualified sign-off**.
- 200-hadith target: **not met**.
- King Fahd Hafs Mushaf in app: **not acquired**.
- Complete 604-page King Fahd layout: **not verified/implemented**.
- Qualified scholar / Qur'an reviewer sign-off: **not recorded**.
- Flutter tests, build, and device QA: **not run in this audit**.

## Primary references consulted

- King Fahd Complex developer platform: https://qurancomplex.gov.sa/quran-dev/
- King Fahd Complex usage rights: https://dm.qurancomplex.gov.sa/rights/
- King Fahd Complex description of reviewed Hafs editions: https://qurancomplex.gov.sa/إصدار-جديد-لمجمع-الملك-فهد-لطباعة-المصحف-الشريف-لم-يُلتزم-فيه-بأن-تنتهي-كل-صفحة-بآية/
- Al-Azhar: Mushaf Review Committee process: https://azhar.eg/details-multi-portal/ArtMID/3500/ArticleID/104719/
- Bukhari 6306: https://sunnah.com/bukhari:6306
- Muslim 2692: https://sunnah.com/muslim:2692
- Abu Dawud 5074: https://sunnah.com/abudawud:5074
- Abu Dawud 5068: https://sunnah.com/abudawud:5068
- Abu Dawud 5090: https://sunnah.com/abudawud:5090
- Bukhari 6406: https://sunnah.com/bukhari:6406
- Muslim 2694: https://sunnah.com/muslim:2694
- Bukhari 527: https://sunnah.com/bukhari:527
- Bukhari 168: https://sunnah.com/bukhari:168
- Muslim 253b: https://sunnah.com/muslim:253b
- Bukhari 6234: https://sunnah.com/bukhari:6234

This is a technical/source audit and release-gate decision, not a fatwa, ijazah, institutional certification, or substitute for a named qualified human review.
