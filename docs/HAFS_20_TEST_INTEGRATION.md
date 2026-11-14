# Hafs 20 isolated test integration

This change adds a strict CSV parser only. It does not register Hafs 20 as an
application Quran source, write to Drift, replace Tanzil, or make the text
available to the normal reading screen.

## Required local assets (not yet committed)

- `project/assets/data/hafs20/Quran_text.csv`
- `project/assets/fonts/Hafs_20.ttf`

The font must be copied byte-for-byte from the supplied archive. Keep its EULA
beside it. Do not modify or convert the font. The WOFF2 file is retained as a
reference artifact; Flutter's native font declaration uses the TTF.

## Remaining integration gates

1. Confirm CSV redistribution terms and publisher provenance.
2. Add the two assets to `pubspec.yaml` after they are actually present.
3. Add a debug-only preview route using a separate in-memory view model and
   `fontFamily: Hafs20`; never route preview records through QuranRepository
   or the app's Quran tables.
4. Run Android shaping checks for marks, ligatures, and baseline placement.
5. Obtain a named qualified editorial review before any production activation.

No page number is assigned to these records: the archive contains no page or
line metadata. Never combine it with the current Tanzil page boundaries.
