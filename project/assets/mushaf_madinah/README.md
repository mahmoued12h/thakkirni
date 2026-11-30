# Madinah Mushaf official page assets

The app's fixed-page reader remains disabled until a complete, verified 604-page bundle is added and reviewed. Never add screenshots, community mirrors, reflowed text, or assets from a different edition.

## Official source

- Publisher page: https://qurancomplex.gov.sa/mushaf-printing
- Current official download portal: https://dm.qurancomplex.gov.sa/
- Direct Hafs archive: https://dm.qurancomplex.gov.sa/Download/1441-AI-hafs.zip
- The download portal currently publishes SHA-256 `280C5D71CA16AAEEB3A343BE1B92C76FA6DF71D0671E202C026FDE12402D9EEF` for this archive. The older qurancomplex.gov.sa page has displayed a different digest; use the digest shown beside the actual download on the official download portal and investigate any disagreement before proceeding.
- Download the archive yourself from the publisher's page. Do not substitute a third-party mirror.
- Copy the SHA-256 currently displayed beside the archive on the official download portal. The script intentionally requires it as an argument. The expected Illustrator filename pattern is a provisional parser assumption and must be checked against the downloaded archive listing before trusting a successful render.

## Preparation script

From the `project/` directory, after downloading the archive and installing Python 3 plus Inkscape:

```bash
python tool/prepare_mushaf_pages.py /path/to/official-archive.zip --expected-sha256=<CURRENT_OFFICIAL_SHA256>
```

The script:
1. Checks the archive against the exact SHA-256 supplied from the official publisher page.
2. Requires a complete, sequential set of 604 Illustrator page files matching the naming pattern currently configured in the script.
3. Renders each page to PNG and records each image's SHA-256 in `assets/mushaf_madinah/page_checksums.pending.json`.
4. Keeps the output explicitly pending; it does not create an approved app manifest.

If the publisher changes the archive, checksum, file naming, page count, or edition, stop and inspect the archive and publisher documentation before changing the script. Do not weaken the checks to force a pass.

## Release gates

- Confirm that the archive is the exact Hafs edition intended for the app.
- Inspect every page and compare the rendered output with the publisher's reference.
- Verify page sequence, page geometry, legibility, verse marks, surah headings and all glyphs.
- Obtain qualified Quranic/editorial review and document the reviewer and scope.
- Only then create the runtime `manifest.json` with 604 page records and hashes, explicit redistribution evidence, and release approval. A successful checksum or render is not scholarly approval.
