// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

/// Repairs for the few records of the pinned hadith editions whose Arabic
/// text lost a letter or a diacritic in the source digitisation (the source
/// carries U+FFFD replacement characters there).
///
/// Each entry inserts only the characters that were lost. The replacement was
/// cross-checked against the same narration in AhmedBaset/hadith-json
/// (https://github.com/AhmedBaset/hadith-json), matching the entire text
/// before and after the damaged run character for character; where the two
/// copies differed anywhere else, the record is not repaired and stays
/// hidden. Nothing else in a repaired record is changed.
///
/// Keyed by edition id, then by the hadith number in that edition.
/// Records with damaged text and no entry here are still hidden.
/// Not scholarly reviewed; the review flag stays "pending review".
const kHadithTextFixes = <String, Map<int, String>>{
  'ara-abudawud': {
    615: 'َ', 741: 'ْ', 975: 'ن', 1840: 'ف', 2165: 'أ', 2440: 'م', 2706: 'ه',
    3014: 'ز', 3215: 'َ', 3561: 'َ', 4909: 'ِ',
  },
  'ara-bukhari': {
    834: 'و', 1748: 'ب', 2898: 'ِ', 3007: 'ت', 3304: '‏', 3733: 'و', 4214: '،',
    4323: 'ْ', 4569: 'ا', 4669: 'ِ', 4913: 'ا', 5167: 'و', 6522: 'ع',
    7370: 'ئ', 7555: 'َ',
  },
  'ara-ibnmajah': {
    407: 'ب', 940: 'ب', 1219: 'َ', 1344: 'َّ', 1980: 'ي', 3013: 'خ', 3731: 'ت',
    4030: 'َ',
  },
  'ara-muslim': {
    305: 'َ', 403: 'ا', 1522: 'ِ', 2363: '،', 2626: 'ف', 2990: 'ف', 4087: 'ض',
    4607: 'ْ', 5519: 'َ', 5520: 'َ', 5770: 'ُ', 6165: 'ع', 6270: 'ح',
    6364: 'ن', 6459: 'ع', 7512: 'ر',
  },
  'ara-nasai': {
    135: 'ع', 268: 'ل', 1298: 'َ', 1944: 'ُ', 2069: '‏', 2218: 'ب', 2746: 'ش',
    2882: 'ل', 3183: 'و', 3317: 'ُ', 4600: 'َّ', 4805: 'ِ',
  },
  'ara-tirmidhi': {
    147: 'ه', 302: 'ك', 767: 'ف', 1049: 'َ', 1284: 'ُ', 2240: 'ُ', 2498: 'ُ',
    3163: 'ُ', 3301: 'ُ', 3450: 'ق', 3538: 'ُ', 3789: 'ح', 3893: 'ل',
  },
};
