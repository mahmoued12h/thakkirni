# Third-party notices

Thakkirni: Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada.

The Thakkirni original source code, documentation and branding (including the
app icon) are licensed GPL-3.0-or-later (see `LICENSE`). Third-party material
bundled in this repository keeps its own license. It is separate work shipped
alongside the program, not relicensed by the GPL. Nothing here changes the
terms those owners set.

| Material | Where | License | Notes |
|---|---|---|---|
| Adhan recordings (4: two CC BY-SA 4.0, two CC0) | `project/assets/audio/` | CC BY-SA 4.0 / CC0 | Unmodified. Copies also in `android/app/src/main/res/raw/`. Attribution in `assets/audio/ATTRIBUTION.md`. If adapted, the adaptation must be shared under CC BY-SA 4.0 or a compatible license (CC BY-SA 4.0 is one-way compatible with GPL-3.0). |
| Amiri Bold (used only to draw the app icon artwork) | `project/assets/branding/OFL-Amiri.txt`, `project/tools/icon/` | SIL OFL 1.1 | The font file is not bundled in the app. The icon image artwork is original. Credit: The Amiri Project Authors, https://github.com/aliftype/amiri |
| KFGQPC Uthmanic Hafs v20 font (`Hafs_20.ttf`, `uthmanic_hafs_v20.ttf`) | `project/assets/fonts/`, `project/assets/data/HAFS_20_FONT_EULA.txt` | KFGQPC font EULA | Free use, copy and distribute. No selling, modifying, subsetting or reverse engineering. Must ship unmodified with its EULA. NOT GPL. |
| KFGQPC Hafs v2.0 data | `project/assets/data/kfgqpc_hafs_v2/` | Publisher terms, no separate data license found | Provisional mirror copy. NOT GPL. See `KFGQPC_HAFS_V2_PROVISIONAL_NOTICE.txt`. |
| Tanzil Uthmani text v1.1 | `project/assets/data/tanzil_*` | CC BY 3.0 with verbatim-only terms | Verbatim copies only, source credit and link to tanzil.net required. NOT GPL. See `TANZIL_NOTICE.txt`. |
| Hadith/adhkar data | `project/assets/data/`, `project/review/` | CC0 1.0 (Jaguar16/open-hadith-data v1.1.0) | See `docs/HADITH_DATABASE_SOURCE_APPROVAL.md`. English translations are not imported. |
| Ibn Rajab al-Hanbali, *al-Takhwif min al-Nar* (Arabic text) | `project/assets/library/takhwif.json` | No free licence identified; shipped credited and removable on objection | Transcribed from a digital edition at islamicbook.ws; not collated against a print; not scholarly reviewed. See `project/THIRD_PARTY_NOTICES.md`. |
| Ibn al-Qayyim, *Hadi al-Arwah* (excerpt, first 5 chapters) | `project/assets/library/hadi_arwah.json` | CC BY-SA (Wikisource contributors) | Arabic Wikisource text split into paragraphs; only 5 chapters exist there, labelled as an excerpt in the app. See `project/THIRD_PARTY_NOTICES.md`. |
| Dart/Flutter packages | `project/pubspec.yaml` | MIT, BSD-2/3-Clause, Apache-2.0 | All GPL-3.0 compatible. |

Review flags on Quran, hadith and adhkar content stay "pending" until a named
qualified reviewer signs off. A license is not a religious approval.

## Hadith library (optional download, not bundled)
Sahih al-Bukhari and Sahih Muslim Arabic text is downloaded on demand from https://github.com/fawazahmed0/hadith-api (ref 1, repository licence: Unlicense). Pinned SHA-256 values are in the app source. Text provenance is not independently verified, the source has no grades, and nothing is scholarly reviewed (pending review).

## Magnetic declination (Qibla compass)
World Magnetic Model 2025 coefficients (NOAA/NCEI and British Geological Survey, US government work, public domain), embedded in project/lib/features/qibla/data/wmm2025_coefficients.dart. Used only to convert the compass's magnetic heading to true north.

## World city list (manual location search)
project/assets/data/world_cities.tsv and world_countries.tsv are derived from GeoNames (https://www.geonames.org), cities with population above 15,000 (cities15000) plus Arabic alternate names and country names. Licence: Creative Commons Attribution 4.0 (https://creativecommons.org/licenses/by/4.0/). Changes: columns reduced to name, Arabic name, country, latitude, longitude, timezone, population. Coordinates and timezones are used only to compute prayer times and the Qibla bearing.

## Prayer-time and Qibla test references
project/test/fixtures/aladhan_reference.json holds times fetched from the public Aladhan API (https://aladhan.com/prayer-times-api) once, as a cross-check only; the app does not call it. solver_reference.py is the astronomical solver written for the tests (NOAA/Meeus equations).


## OpenDua (transliteration and English translation of Hisn al-Muslim)

assets/library/hisn_en.json is a reduced extract (transliteration and English translation, keyed by Hisn al-Muslim entry number) of the OpenDua dataset v0.0.4 (https://opendua.org), by Ihsan Labs at the Human Development Fund, licensed CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Based on Hisn al-Muslim by Sa'id ibn Ali ibn Wahf al-Qahtani. OpenDua makes no ownership claim over the underlying religious texts. Not scholarly reviewed; the review flag stays "pending review". Removable on objection.
