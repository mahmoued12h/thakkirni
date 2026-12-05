// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// Build-time switches.
///
/// The F-Droid build ships without the texts we hold only on a "credited,
/// removable on objection" basis: the hadith books, al-Adhkar and al-Takhwif.
/// The GitHub build keeps everything.
///
/// Turn the reduced build on with:
///   flutter build apk --dart-define=FDROID_FLAVOUR=true
/// and take the matching files out of the bundle first:
///   python3 tools/fdroid_flavour.py strip
/// (`python3 tools/fdroid_flavour.py restore` puts them back).
///
/// The flag hides the screens and skips the loaders; it does not remove files
/// from the APK by itself, so a build that carries no copy needs both steps.
const bool kFdroidFlavour = bool.fromEnvironment('FDROID_FLAVOUR');

/// Library ids (assets/library/<id>.json) that the F-Droid build leaves out.
const Set<String> kFdroidExcludedLibraryIds = <String>{
  'nawawi40', // الأربعون النووية
  'qudsi40', // الأربعون القدسية
  'riyadussalihin', // رياض الصالحين
  'takhwif', // التخويف من النار
  'hisn', // حصن المسلم
  'hisn_en', // Hisn al-Muslim, English rendering
  'adhkar_nawawi', // الأذكار النووية
};

/// Whether a library entry may be shown and loaded in this build.
bool libraryEntryAvailable(String id) =>
    !(kFdroidFlavour && kFdroidExcludedLibraryIds.contains(id));

/// Files under assets/data/ that the F-Droid build leaves out: the athkar and
/// hadith seed batches, the Sahih Muslim review set, and the candidate list.
/// They carry the same texts as the shelves above.
const Set<String> kFdroidExcludedDataFiles = <String>{
  'approved_religious_content_batch_001.json',
  'approved_religious_content_batch_002.json',
  'approved_religious_content_batch_003.json',
  'sahih_muslim_review.json',
  'ADHKAR_DUA_HADITH_CANDIDATES.json',
};
