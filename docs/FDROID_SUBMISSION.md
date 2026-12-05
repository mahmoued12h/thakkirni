# F-Droid submission readiness

Status: prepared 6 December 2026, first release v1.0.0. Nothing has been submitted.
F-Droid is free of charge; there is no fee, no card, no trial. What it costs is
review time (usually weeks) and the work listed under "Blockers" below.

Application id: `com.thakkirni.thakkirni`
Version: 1.0.0 (versionCode 1), tagged `v1.0.0` at commit `f34737e`
Licence: GPL-3.0-or-later
Source: https://github.com/mahmoued12h/thakkirni (public)
Builds from: the `project/` subdirectory (Flutter)

## Ready

- Free software licence (GPL-3.0-or-later), source publicly readable.
- No trackers, no analytics, no ads, no Google Play Services, no Firebase. The
  dependency list in `project/pubspec.yaml` contains no such library, and the
  app talks to no server except the public audio downloads the user asks for.
- No account, no sign-in, no data sent anywhere.
- Version tag `v1.0.0` exists on the tested commit, which F-Droid requires to
  match a released version.
- The author is the repository owner, so the "author does not oppose inclusion"
  requirement is satisfied by him saying yes.
- Upstream metadata added in this repository at `fastlane/metadata/android/`:
  - `en-US/` and `ar/`: `title.txt`, `short_description.txt`,
    `full_description.txt`, `changelogs/1.txt`, `images/icon.png`,
    `images/phoneScreenshots/1..4.png`.

## Blockers that need his decision

F-Droid's inclusion policy requires every asset to carry a valid licence that
allows redistribution. Two groups of files do not clearly meet that today.

1. `project/assets/data/kfgqpc_hafs_v2/hafsData_v2-0.csv` (the Mushaf text the
   reader loads). Our own notice (`THIRD_PARTY_NOTICES.md`, and
   `KFGQPC_HAFS_V2_PROVISIONAL_NOTICE.txt`) says it is a provisional mirror copy
   with no separate data licence found. It cannot simply be deleted: the Mushaf
   reader reads this file.
   Options: (a) obtain explicit redistribution terms for that dataset from its
   provider and keep it; (b) switch the Mushaf text to a source whose terms are
   clear, which is real work and changes the Mushaf; (c) submit as is and let
   the reviewers decide.
2. The hadith books, al-Adhkar and al-Takhwif texts, which we hold on a
   "credited, removable on objection" basis. They have no explicit
   redistribution licence.
   Options: (a) ask the publishers for written permission; (b) ship an F-Droid
   build without those shelves (a flavour), keeping them in the GitHub build;
   (c) submit as is and let the reviewers decide.

The fonts are fine: the KFGQPC EULA permits free use, copying and distribution,
which is what F-Droid asks of non-code assets.

## Build notes for the F-Droid metadata (fdroiddata)

- Repo type git, repository the public GitHub URL, `subdir: project`,
  `flutter: yes`, `gradle: yes`, output
  `build/app/outputs/flutter-apk/app-release.apk` (or the split arm64 one).
- Two preparation steps are needed before the Flutter build, both of which the
  CI already does and both of which run offline:
  1. restore the pinned Hafs font: unzip `Hafs_20.zip` from the repository root
     into `project/assets/fonts/` and check its SHA-256 (the workflow file shows
     the exact expected digest);
  2. generate the database code: `dart run build_runner build
     --delete-conflicting-outputs` inside `project/`.
- `flutter` is not packaged by Debian, so the F-Droid build server has to
  provide it; that is normal for Flutter apps there but worth expecting as a
  review question.

## What still has to happen outside this repository

- A GitLab account, then either a Request For Packaging issue on
  https://gitlab.com/fdroid/rfp or, better, a merge request adding
  `metadata/com.thakkirni.thakkirni.yml` to https://gitlab.com/fdroid/fdroiddata.
  The metadata file needs the descriptive fields (name, summary, licence,
  source, website, author) plus the build recipe above.
- A public website or privacy-policy URL is expected in the listing; the site in
  `site/` is written but not hosted yet.

## Order I would follow

1. Decide the two blockers above.
2. Put the site online so the listing has a privacy policy link.
3. Open the fdroiddata merge request with the build recipe.
4. Answer reviewer questions; keep shipping GitHub releases meanwhile, since the
   F-Droid listing is independent of them.
