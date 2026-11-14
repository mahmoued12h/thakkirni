# Religious Sources and Editorial Review Policy

This policy governs every religious text, quotation, ruling, attribution, grading, and explanatory note shown in Thakkirni. A source being reputable does not by itself make every item in it approved for publication.

## 1. Institutional reference sources

Use official institutional publications first for institutional positions, review procedures, fatwas, and educational material:

- **Al-Azhar Al-Sharif and the Islamic Research Academy (مجمع البحوث الإسلامية)** — primary Egyptian institutional reference for Qur'an-copy review, Qur'anic text and recitation review, and scholarly/research material published by the Academy. Official portal: https://azhar.eg/
- **Egyptian Dar al-Ifta (دار الإفتاء المصرية)** — official Egyptian fatwa reference. Preserve the question context, date, answer, and link; do not turn a case-specific fatwa into a universal ruling. Official portal: https://www.dar-alifta.org/AR/
- **King Fahd Glorious Qur'an Printing Complex (مجمع الملك فهد لطباعة المصحف الشريف)** — institutional reference for printed/digital Mushaf editions, riwayat, Qur'anic studies, and recitation resources. Official portal: https://qurancomplex.gov.sa/
- **Egyptian Ministry of Awqaf (وزارة الأوقاف المصرية)** — official educational and research material, including hadith takhrij methodology. Official portal: https://awkafonline.gov.eg/

These institutions have different mandates. Do not imply that one institution has endorsed the entire application or every item unless written, item-specific approval is actually obtained.

## 2. Qur'an text, script, and page images

- Keep the selected riwayah and edition explicit (default project target: Hafs 'an Asim, Madinah Mushaf layout, only if the actual asset bundle matches that specification).
- Prefer an institutionally reviewed Mushaf master and its authorized digital assets. Al-Azhar's Islamic Research Academy describes its Qur'an committee's review of Mushafs and recorded recitations; see https://azhar.eg/magmaa/details/ArtMID/1097/ArticleID/104719/ and https://azhar.eg/magmaa/details/PgrID/7843/PageID/9/ArtMID/1097/ArticleID/48793.
- Tanzil may be used as a digital text source subject to its terms and notice, and as an independent exact-text comparison where appropriate. It is not, by itself, an Al-Azhar or King Fahd approval certificate. Never alter its Qur'anic text.
- Never synthesize page images from re-typeset text and label them as original Mushaf pages. Record the edition, riwayah, page count, provenance, checksum, and license/permission for every page-image bundle.
- Before release, verify the full expected corpus and metadata, compare every ayah against the chosen reviewed master, validate diacritics and Uthmani orthography, and test page/ayah/juz/hizb navigation offline. Missing or unverified assets must remain unavailable in the UI.

## 3. Hadith, adhkar, Sunnah, and takhrij

- Treat the primary hadith collections and their specific editions/numbering as the source of the matn: Sahih al-Bukhari, Sahih Muslim, the Sunan collections, Muwatta Malik, Musnad Ahmad, and other named primary works as applicable.
- Every hadith record must retain the exact Arabic matn, companion narrator, collection, book/chapter where available, hadith number **and edition/numbering scheme**, source URL or bibliographic reference, and any grading with the scholar/source who gave it.
- Do not assign a grade from memory, infer a grade from a website's search snippet, or merge differing gradings. If scholars differ, preserve the attributed views and explain the difference neutrally.
- Use the Ministry of Awqaf's published takhrij methodology as an educational reference: https://awkafonline.gov.eg/content-sections/112/6623/.
- Secondary indexes (including searchable hadith portals) may help discover references, but must not silently replace checking the original collection and the cited scholarly grading.
- A Sunnah or “abandoned Sunnah” label requires evidence for the practice and a separately documented basis for describing it as neglected/abandoned. Do not infer that label from a single website or from low popularity.

## 4. Tafsir, fatwa, and scholarly differences

- Attribute every tafsir excerpt to its named author, work, editor/edition, volume/page or stable location, and source.
- Attribute every fatwa to the issuing institution/scholar, date, question context, and original URL. A Dar al-Ifta answer is an official institutional answer, but it should not be presented as the only view where recognized jurisprudential disagreement exists.
- Separate Qur'anic text, hadith matn, scholarly explanation, fatwa, and app-authored guidance visually and in the data model.
- Do not create a synthetic consensus. Record recognized disagreement with attribution and without ranking scholars or schools.

## 5. Approval and publication gate

Each item must include: source type, institution/author, exact source reference, edition/version, retrieval date, license/permission where applicable, reviewer, review date, review status, and notes on differences or uncertainty.

Only explicitly reviewed and approved items may be published. Pending, draft, incomplete, untraceable, or rights-unclear records stay hidden. If verification fails, show a clear “content not available yet” state; never fill gaps with generated or guessed religious text.

## 6. Public references checked for this policy

- Al-Azhar / Islamic Research Academy, Qur'an committee review process: https://azhar.eg/magmaa/details/ArtMID/1097/ArticleID/104719/
- Al-Azhar / Islamic Research Academy, committee review and publication role: https://azhar.eg/details-multi-portal/ArtMID/3500/ArticleID/700
- Egyptian Dar al-Ifta: https://www.dar-alifta.org/AR/
- King Fahd Complex: https://qurancomplex.gov.sa/
- Egyptian Ministry of Awqaf, “Takhrij of Hadith: its origin and importance”: https://awkafonline.gov.eg/content-sections/112/6623/

This document records source-selection and review rules; it is not a claim that any institution has certified Thakkirni.


## 7. Project owner decision — Egypt-first source hierarchy (2026-11-14)

The project owner selected Tanzil for the verbatim digital Qur'an text and official Egyptian Al-Azhar sources as the preferred institutional reference for religious editorial material.

- **Qur'an digital text:** retain the exact Tanzil Uthmani source file and its license/notice, byte-level and canonical checksums, and corpus validation. Tanzil is a digital text source only; it must never be described as an Al-Azhar certification. Before public activation, compare the complete text and selected riwayah/edition against a Mushaf reviewed or issued through Al-Azhar's Islamic Research Academy (مجمع البحوث الإسلامية), where an authoritative matching master is available. Record the exact reviewed edition and evidence.
- **Adhkar and du'a:** prioritize directly relevant official publications from Al-Azhar Al-Sharif, especially the Islamic Research Academy (مجمع البحوث الإسلامية) and Al-Azhar Global Fatwa Center (مركز الأزهر العالمي للفتوى الإلكترونية). Store the exact official page/publication URL, title, publication or retrieval date, and exact wording supported by it. A general Al-Azhar page is not evidence for a particular dhikr.
- **Hadith text and attribution:** retain the named primary hadith collection and its edition/numbering as the textual reference. Use Al-Azhar institutional material for corroboration and editorial guidance when it addresses the exact narration. Do not claim Al-Azhar supplied a hadith wording, narrator, or grading unless the cited Al-Azhar source explicitly does so. If no exact Al-Azhar source is found, keep the item pending rather than inventing an institutional citation.
- **Other Egyptian official references:** Egyptian Dar al-Ifta and the Ministry of Awqaf may be recorded as supplementary official sources when directly relevant, but they do not replace the owner's selected Al-Azhar-first preference.
- **No blanket endorsement:** this is the project's source-selection policy, not an endorsement, partnership, certification, or approval by Al-Azhar or any other institution.

Every content record should distinguish `primary_text_source`, `al_azhar_reference` (nullable unless an exact relevant publication is located), `edition`, `source_url`, `retrieved_at`, `reviewer`, `reviewed_at`, and `review_status`. Existing pending records remain pending until exact text comparison and qualified editorial sign-off are documented.


## 8. Project owner decision — King Fahd Complex primary Qur'an source (2026-11-14)

The project owner has selected the King Fahd Glorious Qur'an Printing Complex (مجمع الملك فهد لطباعة المصحف الشريف) as the primary institutional source for the application's Qur'an text, specifically the Hafs 'an Asim narration.

Official developer platform: https://qurancomplex.gov.sa/quran-dev/

Official platform documentation identifies developer-ready Qur'an data formats including XML, JSON, SQL, CSV, Excel, HTML5 and TXT. The platform describes the data as Uthmanic-script text aligned with the Madinah Mushaf. The Hafs Unicode Uthmanic data package exposes verse-level text and metadata including surah number/name, ayah number, page, juz, line positions, and Uthmanic Unicode text. The platform also distinguishes the smart-device verse-text font/package from full-page Madinah Mushaf page artwork; do not claim that verse-level data reproduces complete printed page layout.

Migration and release rules:
- Treat the existing Tanzil Uthmani v1.1 files as legacy comparison material only. Do not delete them until the replacement has been downloaded, validated, and integrated.
- Do not silently relabel Tanzil content as King Fahd content, and do not change the Tanzil manifest's publisher, edition, checksums, or review flags.
- Acquire the official Hafs developer package directly from the King Fahd platform. Preserve the original archive and README/license notices unchanged; record the exact package name, version/update date, download URL, retrieval time, and all publisher-provided hashes.
- Parse the official package using its documented schema. Verify all 114 surahs, all 6,236 ayahs, each surah's exact verse count and sequence, unique verse keys, non-empty Uthmanic text, and the complete page/juz/line metadata where supplied.
- Verify publisher-provided file hashes before parsing. Generate a separate local SHA-256 inventory for every retained asset. A locally generated hash is an integrity fingerprint, not a publisher attestation.
- Compare every ayah text byte-for-byte/code-point-for-code-point against the acquired official package after parsing, and record differences against the legacy Tanzil copy without using Tanzil as the authority.
- Run automated tests and inspect representative rendered pages/ayahs on Android, including diacritics, Quranic marks, fonts, line breaks, and offline behavior.
- Do not set `editor_reviewed`, `reviewer`, or `verificationStatus=verified` merely because the download hash and structural tests pass. Those fields require a documented qualified editorial review of the exact package and its rendered output.
- Until the official package is acquired and the complete validation suite passes, keep the Quran unavailable for public reading and report the migration as pending. No Al-Azhar endorsement or partnership is implied by selecting the King Fahd Complex as the source.

## 9. Project owner decision — trusted-source content approval (2026-11-14)

The project owner has approved a practical content policy: religious texts, hadiths, adhkar, and duas may be approved for in-app publication when they are traceable to a trusted book or reliable institutional/academic source. **A separate Al-Azhar endorsement is not required for every individual item.** The exact text and attribution still must be checked.

Apply source-appropriate approval:
- **Qur'an:** use the selected King Fahd Complex Hafs package and complete corpus/sequence/text validation before activation.
- **Sahih al-Bukhari and Sahih Muslim:** a narration may be approved from a specified edition after checking its exact Arabic wording, narrator, and location/number. Do not infer additional commentary or legal rulings from the hadith alone.
- **Sunan collections, Muwatta, Musnads, and other hadith works:** the book is a primary source for transmission, not a blanket guarantee that every narration is authentic. Preserve the exact narration and edition; display a grading only when attributed to a named grading source.
- **Trusted adhkar/dua compilations** (including Hisn al-Muslim and al-Adhkar by al-Nawawi): may serve as trusted collection/index sources. Verify the cited original hadith/Qur'an source and wording before approval; the compiler's reputation does not make every included report authentic.
- **Institutional and scholarly websites:** accept item-specific pages with clear wording and citations. A general homepage, search snippet, or unattributed social post is insufficient.

Minimum per-record publication checks:
1. Identify the exact trusted source and stable location (book/chapter/hadith number/page or direct item URL).
2. Match the Arabic wording to that source; do not synthesize variants or silently normalize the stored original.
3. Preserve narrator, collection, edition/numbering, source link, and the source-attributed grading where available.
4. Keep differing wordings and gradings separately attributed. If no grade is supplied, record “not stated in this source”; never guess.
5. Verify redistribution rights for the actual digital edition, translations, and assets. A reliable religious source is not automatically copyright-free.
6. Editorial review is a source-and-text fidelity check; a separate institutional endorsement or fatwa is not required for every item.

Consequently, qualifying records may move to approved once these checks are complete; they need not remain pending solely because there is no item-specific Al-Azhar citation. This decision does not automatically approve an entire imported database without record-level checks.
