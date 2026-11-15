# Thakkirni — Religious Library Audit
Date: 2026-11-15
Branch: `work/requirements-baseline-2026-11`
Scope: bundled JSON batches 001–003; source/reference spot-check against the cited hadith pages and Dorar records.

## Inventory result
- Batch 001: 4 dhikr/dua rows, 3 hadith rows, 2 source rows.
- Batch 002: 3 dhikr/dua rows, 3 hadith rows, 4 source rows.
- Batch 003: 6 dhikr/dua rows, 0 hadith rows, 1 source row.
- Total: **13 dhikr/dua rows and 6 hadith rows** (6 unique hadith IDs; 13 unique dhikr IDs).
- No duplicate IDs were found in these three JSON batches.
- Every content row's `source_id` resolves to a source row within the combined batches.
- Required text/reference fields are populated for all 19 rows.
- The Hisn al-Muslim source record has no SHA-256 digest in batches 002/003; this remains an outstanding provenance/integrity item.

## Source checks completed

The following cited pages were located and their displayed Arabic text, narrator/reference, and where available grading were checked against the corresponding batch records:

### Dhikr and dua
- Bukhari 6306 — Sayyid al-Istighfar; Shaddad ibn Aws; daytime and nighttime wording supported by the narration. https://sunnah.com/bukhari:6306
- Muslim 2692 — `سبحان الله وبحمده` one hundred times in the morning and evening; Abu Hurairah. https://sunnah.com/muslim:2692
- Abu Dawud 5074 — the supplication for well-being; Abdullah ibn Umar; the page shows the variant `عوراتي وآمن روعاتي` in Uthman's version and grades it Sahih (Al-Albani). https://sunnah.com/abudawud:5074
- Abu Dawud 5068 — `اللهم بك أصبحنا...` and its evening wording; Abu Hurairah; page shows Sahih (Al-Albani). https://sunnah.com/abudawud/43/296
- Abu Dawud 5090 — `اللهم عافني في بدني...` and the additional refuge wording in the Abbas route; Abu Bakrah. Dorar records the source text and grading; one record reports “إسناده حسن في المتابعات والشواهد” and Al-Albani “إسناده حسن”. Preserve the route/variant note and do not collapse all additions into one unqualified wording. https://dorar.net/h/PkVx8SP5?osoul=1 and https://dorar.net/h/X085ab3d?osoul=1

### Hadiths
- Bukhari 6406 — Abu Hurairah; the displayed Arabic order is `سبحان الله العظيم، سبحان الله وبحمده`. https://sunnah.com/bukhari/80/101
- Muslim 2694 — Abu Hurairah; its Arabic order is `سبحان الله وبحمده، سبحان الله العظيم`. This differs in ordering from the Bukhari record and must remain source-specific; do not normalize/merge. https://sunnah.com/muslim:2694
- Bukhari 527 — prayer at its appointed time; page title says Abdullah, while the chain describes “the owner of this house” and points to Abdullah's house. Keep the narrator metadata edition-aware rather than silently inferring beyond the displayed wording. https://sunnah.com/bukhari/9
- Bukhari 168 — Aisha; right-side preference wording matches the batch. https://sunnah.com/bukhari:168
- Muslim 253b — Aisha; siwak on entering the house matches the batch. https://sunnah.com/muslim:253b
- Bukhari 6234 — Abu Hurairah; greeting order wording matches the batch. https://sunnah.com/bukhari/79/8

## Publication decision
**Decision: do not approve the current library for public release.** The source pages and selected wording can be used as reference checks, but they do not constitute a qualified scholarly sign-off or grant a blanket right to bundle and redistribute a collection. IslamHouse identifies downloadable editions of Hisn al-Muslim, but the specific reuse terms for the bundled excerpts/edition have not been established here. The repository's earlier identical SHA-256 values across unrelated source records were not evidence of source integrity and have been removed from the batch source metadata. The three batch files are being normalized to `reference_checked_not_publication_approved`; each row remains `pending_editorial_review` until exact payload review, qualified sign-off, and rights clearance.

## Remaining work, prioritized
1. Obtain written reuse permission or a clearly applicable license for the exact Hisn al-Muslim edition and any bundled digital source; do not treat a download link as a redistribution license.
2. Have a qualified reviewer sign off on the exact in-app Arabic payloads, diacritics, narrator attribution, route variants, and grades; store reviewer identity/date/edition.
3. Recompute SHA-256 for the frozen app payload files after the approved text is fixed; do not copy a source-level digest into multiple records.
4. Expand the hadith library toward the owner's target of 200 distinct, non-duplicated records; this current seed has only 6.
5. Update the manifest/review register after the sign-off; do not mark the whole library approved based only on source-page availability.

This audit was performed from repository contents and public source pages. No Flutter analyzer, app build, or device test was run as part of this content audit.


## Final disposition update — 2026-11-15
- Corrected the three batch release labels to `reference_checked_not_publication_approved`.
- Corrected source metadata in batch 001–003: removed unsubstantiated repeated SHA-256 values and narrowed license statements; source reference checks are not a publication license or scholarly approval.
- Batch 001, 002, and 003 now carry explicit non-publication status. No record was promoted to approved for in-app release.
- IslamHouse's page identifies a downloadable approved edition and links to PDF/DOCX variants, but this alone does not establish the rights to repackage excerpts in this app. See source page: https://islamhouse.com/ar/books/2522.
- No qualified human reviewer sign-off, complete 200-hadith library, Flutter test, build, or device validation was completed in this pass.
