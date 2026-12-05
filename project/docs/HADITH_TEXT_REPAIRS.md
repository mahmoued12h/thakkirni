# Hadith text repairs

The six hadith editions the app downloads (fawazahmed0/hadith-api, ref 1,
repository licence Unlicense) contain 75 records whose Arabic text carries
U+FFFD replacement characters: the digitisation lost a letter or a diacritic
at that point. The app used to hide those records.

Each one was repaired by inserting only the lost characters, cross-checked
against the same narration in AhmedBaset/hadith-json
(https://github.com/AhmedBaset/hadith-json, `db/by_book/the_9_books/`). A
record was repaired only when the whole text before the damaged run and the
whole text after it matched that second copy character for character; the
repair is the second copy's characters for the lost span, and nothing else in
the record changes. Where no such match existed the record stays hidden, so
the app still never shows a guess.

The repairs live in `lib/features/library/data/hadith_text_fixes.dart`, keyed
by edition and hadith number. The second copy is not bundled: it was used
only for this verification, and the pinned editions and their SHA-256 checks
are unchanged.

None of this is scholarly reviewed; the review flag stays "pending review".

| Edition | Book | Hadith no. | Lost text replaced with |
|---|---|---|---|
| Sahih al-Bukhari | 10 | 834 | و |
| Sahih al-Bukhari | 25 | 1748 | ب |
| Sahih al-Bukhari | 56 | 2898 | (only kasra) |
| Sahih al-Bukhari | 56 | 3007 | ت |
| Sahih al-Bukhari | 59 | 3304 | ‏ (RLM) |
| Sahih al-Bukhari | 62 | 3733 | و |
| Sahih al-Bukhari | 64 | 4214 | ، |
| Sahih al-Bukhari | 64 | 4323 | (only sukun) |
| Sahih al-Bukhari | 65 | 4569 | ا |
| Sahih al-Bukhari | 65 | 4669 | (only kasra) |
| Sahih al-Bukhari | 65 | 4913 | ا |
| Sahih al-Bukhari | 67 | 5167 | و |
| Sahih al-Bukhari | 81 | 6522 | ع |
| Sahih al-Bukhari | 96 | 7370 | ئ |
| Sahih al-Bukhari | 97 | 7555 | (only fatha) |
| Sahih Muslim | 1 | 305 | (only fatha) |
| Sahih Muslim | 1 | 403 | ا |
| Sahih Muslim | 5 | 1522 | (only kasra) |
| Sahih Muslim | 12 | 2363 | ، |
| Sahih Muslim | 13 | 2626 | ف |
| Sahih Muslim | 15 | 2990 | ف |
| Sahih Muslim | 22 | 4087 | ض |
| Sahih Muslim | 32 | 4607 | (only sukun) |
| Sahih Muslim | 0 | 5519 | (only fatha) |
| Sahih Muslim | 37 | 5520 | (only fatha) |
| Sahih Muslim | 39 | 5770 | (only damma) |
| Sahih Muslim | 43 | 6165 | ع |
| Sahih Muslim | 44 | 6270 | ح |
| Sahih Muslim | 44 | 6364 | ن |
| Sahih Muslim | 44 | 6459 | ع |
| Sahih Muslim | 0 | 7512 | ر |
| Sunan Abi Dawud | 2 | 615 | (only fatha) |
| Sunan Abi Dawud | 2 | 741 | (only sukun) |
| Sunan Abi Dawud | 2 | 975 | ن |
| Sunan Abi Dawud | 11 | 1840 | ف |
| Sunan Abi Dawud | 12 | 2165 | أ |
| Sunan Abi Dawud | 14 | 2440 | م |
| Sunan Abi Dawud | 15 | 2706 | ه |
| Sunan Abi Dawud | 20 | 3014 | ز |
| Sunan Abi Dawud | 21 | 3215 | (only fatha) |
| Sunan Abi Dawud | 24 | 3561 | (only fatha) |
| Sunan Abi Dawud | 43 | 4909 | (only kasra) |
| Jami at-Tirmidhi | 1 | 147 | ه |
| Jami at-Tirmidhi | 2 | 302 | ك |
| Jami at-Tirmidhi | 8 | 767 | ف |
| Jami at-Tirmidhi | 10 | 1049 | (only fatha) |
| Jami at-Tirmidhi | 14 | 1284 | (only damma) |
| Jami at-Tirmidhi | 33 | 2240 | (only damma) |
| Jami at-Tirmidhi | 37 | 2498 | (only damma) |
| Jami at-Tirmidhi | 47 | 3163 | (only damma) |
| Jami at-Tirmidhi | 47 | 3301 | (only damma) |
| Jami at-Tirmidhi | 48 | 3450 | ق |
| Jami at-Tirmidhi | 48 | 3538 | (only damma) |
| Jami at-Tirmidhi | 49 | 3789 | ح |
| Jami at-Tirmidhi | 49 | 3893 | ل |
| Sunan an-Nasa'i | 1 | 135 | ع |
| Sunan an-Nasa'i | 1 | 268 | ل |
| Sunan an-Nasa'i | 13 | 1298 | (only fatha) |
| Sunan an-Nasa'i | 21 | 1944 | (only damma) |
| Sunan an-Nasa'i | 21 | 2069 | ‏ (RLM) |
| Sunan an-Nasa'i | 22 | 2218 | ب |
| Sunan an-Nasa'i | 24 | 2746 | ش |
| Sunan an-Nasa'i | 24 | 2882 | ل |
| Sunan an-Nasa'i | 25 | 3183 | و |
| Sunan an-Nasa'i | 26 | 3317 | (only damma) |
| Sunan an-Nasa'i | 44 | 4600 | (only shadda + fatha) |
| Sunan an-Nasa'i | 45 | 4805 | (only kasra) |
| Sunan Ibn Majah | 1 | 407 | ب |
| Sunan Ibn Majah | 5 | 940 | ب |
| Sunan Ibn Majah | 5 | 1219 | (only fatha) |
| Sunan Ibn Majah | 5 | 1344 | (only shadda + fatha) |
| Sunan Ibn Majah | 9 | 1980 | ي |
| Sunan Ibn Majah | 25 | 3013 | خ |
| Sunan Ibn Majah | 33 | 3731 | ت |
| Sunan Ibn Majah | 36 | 4030 | (only fatha) |
