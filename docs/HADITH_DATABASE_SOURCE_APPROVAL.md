# Hadith and Dua Database — Approved Digital Source for Integration

**Decision date:** 2026-11-14  
**Decision:** Approved as the project's primary downloadable Arabic data source, subject to the integrity and editorial controls below.  
**This is a source/license approval, not a claim that every extracted record has been individually authenticated or approved for religious display.**

## Selected source

- Project: [Jaguar16/open-hadith-data](https://github.com/Jaguar16/open-hadith-data)
- Immutable release: [v1.1.0 — Hisn al-Muslim collection](https://github.com/Jaguar16/open-hadith-data/releases/tag/v1.1.0)
- Release date: 2026-02-11
- Data license: CC0 1.0 Universal for the structured dataset.
- Arabic text statement: the dataset publisher states that the original Arabic hadith texts are public domain.
- Data provenance: extracted automatically from Sunnah.com; the dataset publisher explicitly disclaims guarantees of completeness and correctness.
- Preferred import package: `collections-json.zip`
- Package size: 20,878,187 bytes
- Publisher-provided SHA-256: `13ffb061ea3afbfb009c015d76daf4a5c131fa966574f77ab8c2841a019972d2`
- Release asset: https://github.com/Jaguar16/open-hadith-data/releases/download/v1.1.0/collections-json.zip
- Alternative SQLite asset: `hadiths.db`, 174,276,608 bytes, SHA-256 `5ef0c003319476898a1e090c7885984c28d6b4b715168c26a32d049ddab73caf`.

## Requested collections present in the release

The release README documents these collection counts (they are source-reported counts, not independently verified counts):

| Collection | Source-reported records |
|---|---:|
| Sahih al-Bukhari | 7,252 |
| Sahih Muslim | 3,087 |
| Sunan Abi Dawud | 5,274 |
| Jami' at-Tirmidhi | 3,954 |
| Sunan an-Nasa'i | 5,754 |
| Sunan Ibn Majah | 4,339 |
| Muwatta Malik | 1,846 |
| Riyad as-Salihin | 1,896 |
| 40 Hadith an-Nawawi | 42 |
| Hisn al-Muslim | 268 duas in 132 chapters |

The same release also includes other hadith compilations. The upstream README describes 46,891 hadith records across 17 hadith collections, plus Hisn al-Muslim as a dua collection.

## License decision and restrictions

1. The upstream `DATA_LICENSE.md` dedicates the structured data to CC0 1.0 and permits copying, modification, distribution, and commercial use.
2. The upstream license states that the original Arabic hadith texts are public domain.
3. **Do not import or redistribute the English translations** from this dataset. The upstream license explicitly says they are sourced from Sunnah.com and may be subject to translator/publisher copyright; Sunnah.com's developer page says its API exposes only part of its data and an offline dump is not currently available.
4. Retain attribution to the upstream dataset and its release, even though CC0 does not require attribution. Preserve the upstream license and provenance documents with the imported data.
5. Do not imply Sunnah.com, any publisher, Al-Azhar, or any other institution has endorsed Thakkirni.

## Required ingestion and quality gates

- Pin the import to release tag `v1.1.0`; never import from a moving `main` branch.
- Download only the Arabic collection data required by Thakkirni. Keep the original archive unchanged and retain the license/provenance notices.
- Verify the archive SHA-256 against the release asset digest above before extraction.
- Inventory archive entries, reject path traversal, and record per-file SHA-256 hashes.
- Parse and validate all collection IDs, names, book/chapter references, hadith numbers, Arabic text, narrator, isnad/matn separation, source references, grades, and source URLs where available.
- Preserve source-specific wording and numbering. Never merge variants from different collections into one synthetic matn.
- Keep a field's missing value missing. Do not infer narrator, grade, edition, or numbering from a neighbouring record or a search result.
- Keep source grade distinct from any independent scholarly grade; preserve who supplied the grade and the exact source.
- Run duplicate, empty-text, invalid-reference, encoding, Arabic normalization/search-index, and collection-count audits.
- Compare representative and anomalous records against the cited collection pages and authenticated printed editions. Record the edition/numbering scheme; the scraped dataset is an import source, not a substitute for the printed critical edition.
- Store exact source URLs, upstream release, license, archive digest, retrieval timestamp, and import tool version in the app's source registry.
- Only publish records that pass the app's content gate. This release's CC0 license does not itself certify every hadith's grade or authorize us to label every record `approved`.

## Official/primary source references

- Upstream README and collection inventory: https://github.com/Jaguar16/open-hadith-data
- Upstream data license: https://github.com/Jaguar16/open-hadith-data/blob/main/DATA_LICENSE.md
- Immutable release: https://github.com/Jaguar16/open-hadith-data/releases/tag/v1.1.0
- Sunnah.com developer/API policy: https://sunnah.com/developers
- HadeethEnc Arabic downloads and reuse terms: https://hadeethenc.com/ar/home (downloaded translations may be republished only without modification/addition/deletion, with publisher/source attribution, version, and transcript information retained; update to latest version and notify source of notes).
- Hisn al-Muslim institutional download page: https://risala.prh.gov.sa/ar/content/51

## Status

- **Approved:** upstream digital dataset as the selected Arabic import source and CC0 structured-data license, subject to the restrictions above.
- **Not yet completed by this decision:** downloading the release archive into the Thakkirni repository/build pipeline, checksum verification in CI, extraction, schema mapping, local SQLite integration, full per-record audit, and Android UI/search/widget integration.
- No hadith or dua record is automatically promoted to a religious editorial approval status by this source-selection decision.
