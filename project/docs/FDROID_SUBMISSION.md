
## Reduced build: hadith, al-Adhkar and al-Takhwif left out

The texts we hold on a "credited, removable on objection" basis are not shipped in the
F-Droid build. The GitHub build keeps everything.

Build it with two steps:

```bash
python3 tools/fdroid_flavour.py strip                      # removes 7 files from assets/library/
flutter build apk --release --dart-define=FDROID_FLAVOUR=true
python3 tools/fdroid_flavour.py restore                    # puts the files back afterwards
```

- The flag (`kFdroidFlavour` in `lib/core/config/build_flavour.dart`) hides the
  الحديث, الجنة والنار (only التخويف) and الأذكار والأدعية shelves, the "صحيح البخاري
  وصحيح مسلم" download card, the الأدعية entry in المزيد, and the companion's adhkar
  suggestions. The library keeps حادي الأرواح, which is Wikisource under CC BY-SA.
- `kFdroidExcludedLibraryIds` and the `IDS` list in `tools/fdroid_flavour.py` must stay
  identical; `test/build_flavour_test.dart` fails if they drift apart, and also checks
  that every listed file exists in the repository.
- `python3 tools/fdroid_flavour.py restore` needs a clean git tree for `assets/library/`;
  CI always builds the full tree, so the flag is off everywhere except an F-Droid build.

The same strip step also removes the athkar and hadith seed data
(`assets/data/approved_religious_content_batch_00{1,2,3}.json`,
`assets/data/sahih_muslim_review.json`, `assets/data/ADHKAR_DUA_HADITH_CANDIDATES.json`), and
`AthkarContentSeed` returns early under the flag instead of reading them. They carry the
same texts on the same basis as the shelves above.

The Mushaf text and its font (`assets/data/kfgqpc_hafs_v2/`, `assets/fonts/Hafs_20.ttf`)
stay in both builds: the Complex publishes the digital Madinah Mushaf for free use in
software, and a written confirmation was requested from them by email. Until it answers,
this file is the honest state of that permission: requested, pending.
