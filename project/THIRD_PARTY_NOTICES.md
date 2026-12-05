# Third-party notices

Thakkirni: Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada.

The Thakkirni original source code, documentation and branding (including the
app icon) are licensed GPL-3.0-or-later (see `LICENSE`). Third-party material
bundled in this repository keeps its own license. It is separate work shipped
alongside the program, not relicensed by the GPL. Nothing here changes the
terms those owners set.

| Material | Where | License | Notes |
|---|---|---|---|
| Adhan recordings (6: two CC BY-SA 4.0, two CC0, one CC BY 3.0, one public domain as stated on Commons) | `assets/audio/` | CC BY-SA 4.0 / CC0 / CC BY 3.0 / PD | Unmodified. Two are short clips (Madeenah 30 s, Aishatu98 42 s), labelled as such in the app. Copies also in `android/app/src/main/res/raw/`. Attribution in `assets/audio/ATTRIBUTION.md`. If adapted, the adaptation must be shared under CC BY-SA 4.0 or a compatible license (CC BY-SA 4.0 is one-way compatible with GPL-3.0). |
| Amiri Bold (used only to draw the app icon artwork) | `assets/branding/OFL-Amiri.txt`, `tools/icon/` | SIL OFL 1.1 | The font file is not bundled in the app. The icon image artwork is original. Credit: The Amiri Project Authors, https://github.com/aliftype/amiri |
| KFGQPC Uthmanic Hafs v20 font (`Hafs_20.ttf`, `uthmanic_hafs_v20.ttf`) | `assets/fonts/`, `assets/data/HAFS_20_FONT_EULA.txt` | KFGQPC font EULA | Free use, copy and distribute. No selling, modifying, subsetting or reverse engineering. Must ship unmodified with its EULA. NOT GPL. |
| KFGQPC Hafs v2.0 data | `assets/data/kfgqpc_hafs_v2/` | Publisher terms, no separate data license found | Provisional mirror copy. NOT GPL. See `KFGQPC_HAFS_V2_PROVISIONAL_NOTICE.txt`. |
| Tanzil Uthmani text v1.1 | `assets/data/tanzil_*` | CC BY 3.0 with verbatim-only terms | Verbatim copies only, source credit and link to tanzil.net required. NOT GPL. See `TANZIL_NOTICE.txt`. |
| Hadith/adhkar data | `assets/data/`, `review/` | CC0 1.0 (Jaguar16/open-hadith-data v1.1.0) | See `docs/HADITH_DATABASE_SOURCE_APPROVAL.md`. English translations are not imported. |
| Ibn Rajab al-Hanbali, *al-Takhwif min al-Nar* (Arabic text) | `assets/library/takhwif.json` | No free licence identified; shipped credited and removable on objection | Transcribed from a digital edition at islamicbook.ws, not collated against a printed copy, not scholarly reviewed. See below. |
| Ibn al-Qayyim, *Hadi al-Arwah ila Bilad al-Afrah* (excerpt, first 5 chapters) | `assets/library/hadi_arwah.json` | CC BY-SA (Wikisource contributors) | Arabic Wikisource text, split into paragraphs. Incomplete by nature: only 5 of the book's chapters are typed there. Attribution and share-alike noted below. |
| Dart/Flutter packages | `pubspec.yaml` | MIT, BSD-2/3-Clause, Apache-2.0 | All GPL-3.0 compatible. |

Review flags on Quran, hadith and adhkar content stay "pending" until a named
qualified reviewer signs off. A license is not a religious approval.

## Hadith library (optional download, not bundled)
Al-Adhkar an-Nawawiyya (assets/library/adhkar_nawawi.json, 1,476 entries) is built from the database of the GPL-3.0 app https://github.com/muslimpack/Al-Azkar (alazkar/assets/db/Al-Azkar.db). Only the Arabic text, the source references and the repeat count were kept; the grading (hokm) and virtue (fadl) fields written by that project were dropped and nothing is graded here. Quran passages that the database references by verse number were filled in from the Tanzil Uthmani text (CC BY 3.0, credited above). The original digitizer of the book text is not named, so the app's owner accepted this risk knowingly and the book is removed on request of a rights holder (one file plus one line in islamic_library_screen.dart). Not scholarly reviewed (pending review).

Hadith Arabic text (Sahih al-Bukhari, Sahih Muslim, Sunan Abi Dawud, Jami at-Tirmidhi, Sunan an-Nasa'i, Sunan Ibn Majah) is downloaded on demand from https://github.com/fawazahmed0/hadith-api (ref 1, repository licence: Unlicense), never bundled in the APK, and each file is checked against a pinned SHA-256. The licence covers the repository; the original owner of the digitized text is not identified (the text matches sunnah.com, which says its Arabic came from al-eman.com and other sources), so the app's owner accepted this risk knowingly and any edition is removed on request of a rights holder (each is one entry in lib/features/library/data/hadith_library_service.dart). There are no grades in the source and nothing is scholarly reviewed (pending review). Records with empty text are left out. 75 records whose source text carries U+FFFD replacement characters (the digitisation lost a letter or a diacritic) are repaired: only the lost characters are inserted, taken from the same narration in AhmedBaset/hadith-json (https://github.com/AhmedBaset/hadith-json, not bundled, used only for this check), matched character for character on the whole text before and after the damaged run. Every repair is listed in `docs/HADITH_TEXT_REPAIRS.md`. Records with damaged text and no such match stay hidden, and both counts are shown in the reader.

## Magnetic declination (Qibla compass)
World Magnetic Model 2025 coefficients (NOAA/NCEI and British Geological Survey, US government work, public domain), embedded in project/lib/features/qibla/data/wmm2025_coefficients.dart. Used only to convert the compass's magnetic heading to true north.

## World city list (manual location search)
project/assets/data/world_cities.tsv and world_countries.tsv are derived from GeoNames (https://www.geonames.org), cities with population above 15,000 (cities15000) plus Arabic alternate names and country names. Licence: Creative Commons Attribution 4.0 (https://creativecommons.org/licenses/by/4.0/). Changes: columns reduced to name, Arabic name, country, latitude, longitude, timezone, population. Coordinates and timezones are used only to compute prayer times and the Qibla bearing.

## Prayer-time and Qibla test references
project/test/fixtures/aladhan_reference.json holds times fetched from the public Aladhan API (https://aladhan.com/prayer-times-api) once, as a cross-check only; the app does not call it. solver_reference.py is the astronomical solver written for the tests (NOAA/Meeus equations).

## Library texts (assets/library)

Arabic texts of the Forty Hadith of an-Nawawi, Forty Hadith Qudsi, Riyad as-Salihin and Hisn al-Muslim are taken unmodified (Arabic only; English translations and grades are not included) from the open-hadith-data project, v1.1.0 (https://github.com/Jaguar16/open-hadith-data), whose structured data is released under CC0 1.0. These texts have not been scholarly reviewed; the review flag stays "pending review".

## Quran recitations (downloaded on request)

Per-ayah recordings of Mahmoud Khalil Al-Husary (Murattal and Mujawwad), Abdul Basit Abdus-Samad (Murattal and Mujawwad), Yasser Ad-Dussary, Mohamed Siddiq Al-Minshawi (Murattal and Mujawwad), Maher Al-Muaiqly, Abdulrahman As-Sudais, Saud Ash-Shuraym and Ali Al-Hudhaify are downloaded from EveryAyah.com only when the user asks, stored unmodified on the device, and never bundled in the app. EveryAyah states no licence; copyright in each recitation stays with the reciter or the rights holder, and any recitation is removed on request (each reciter is one entry in lib/features/audio/reciter_registry.dart). The owner accepted this risk knowingly. The Minshawi edition is still being checked for sections read by other voices and is not presented as a complete recitation by him.

## Tafsir (assets/tafsir)
- التفسير الميسر (Al-Tafsir al-Muyassar), King Fahd Glorious Quran Printing Complex. Obtained from QuranEnc.com (key arabic_moyassar, SQLite download, 6,236 ayat, 2026-12-03) and bundled without modification. QuranEnc permits download and republication on these terms: no modification, addition or deletion; clear credit to the publisher and QuranEnc.com; version stated; transcript information kept; notes sent to the source; updates followed; no inappropriate advertising (quranenc.com terms page, read 2026-12-03). Credit is shown on the tafsir sheet. The app does not claim scholarly review of any content.

## Ibn Rajab al-Hanbali, *al-Takhwif min al-Nar* (التخويف من النار)

`assets/library/takhwif.json` holds the Arabic text of *al-Takhwif min al-Nar wa'l-Ta'rif bi-Hal Dar al-Bawar* by Ibn Rajab al-Hanbali, in 73 chapters. The text was transcribed from a digital edition published at islamicbook.ws (https://www.islamicbook.ws/amma/altkhwif-mn-alnar.html) and split into paragraphs; nothing was added, translated or abridged. No free licence covering that digital edition could be identified, so the text ships on the same credited, removable-on-objection basis the app's owner accepted for other accepted-risk content: it is removed on request of a rights holder. It has not been collated against a printed copy and is not scholarly reviewed; the review flag stays "pending review".

## Ibn al-Qayyim, *Hadi al-Arwah ila Bilad al-Afrah* (حادي الأرواح إلى بلاد الأفراح), excerpt

`assets/library/hadi_arwah.json` holds the first five chapters of *Hadi al-Arwah* by Ibn al-Qayyim, taken from the Arabic Wikisource text at https://ar.wikisource.org/wiki/حادي_الأرواح_إلى_بلاد_الأفراح (contributors of Arabic Wikisource, CC BY-SA). Wikisource carries only those five chapters as typed text; the rest of the book is not available there, so the app ships an openly labelled excerpt and says so inside the book itself. The only change is splitting the text into paragraphs; that adaptation and the text stay under CC BY-SA, which does not affect the GPL-3.0-or-later licence of the program itself. Nothing has been collated against a printed copy and nothing is scholarly reviewed; the review flag stays "pending review".

## OpenDua (transliteration and English translation of Hisn al-Muslim)

assets/library/hisn_en.json is a reduced extract (transliteration and English translation, keyed by Hisn al-Muslim entry number) of the OpenDua dataset v0.0.4 (https://opendua.org), by Ihsan Labs at the Human Development Fund, licensed CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Based on Hisn al-Muslim by Sa'id ibn Ali ibn Wahf al-Qahtani. OpenDua makes no ownership claim over the underlying religious texts. Not scholarly reviewed; the review flag stays "pending review". Removable on objection.
