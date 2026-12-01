import 'dart:math' as math;

/// Offline "smart" search for Arabic religious text: no network, no AI model.
/// Pipeline: normalise, light stemming, topic aliases (search aids only, they
/// make no religious claim), fuzzy matching for spelling mistakes, BM25
/// ranking and "did you mean" suggestions from the corpus vocabulary.

String normalizeForSearch(String input) {
  return input
      // Uthmani spelling writes a long a as a small dagger alef (waw + dagger
      // for صلاة, ربا): turn it into a real alef so typed spelling matches.
      .replaceAll('\u0648\u0670', '\u0627')
      .replaceAll('\u0670', '\u0627')
      .replaceAll(RegExp('[\u064B-\u065F\u06D6-\u06ED\u0640]'), '')
      .replaceAll(RegExp('\u0627{2,}'), '\u0627')
      .replaceAll(RegExp('[\u0625\u0623\u0622\u0671]'), '\u0627')
      .replaceAll('\u0649', '\u064A')
      .replaceAll('\u0624', '\u0648')
      .replaceAll('\u0626', '\u064A')
      .replaceAll('\u0629', '\u0647')
      .replaceAll(RegExp(r'[^\p{L}\p{N} ]', unicode: true), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();
}

const _prefixes = ['وال', 'فال', 'بال', 'كال', 'لل', 'ال', 'و', 'ف', 'ب', 'ل', 'س'];
const _suffixes = ['كم', 'هم', 'هن', 'نا', 'ها', 'ون', 'ين', 'ان', 'ات', 'ه', 'ك', 'ي', 'ا'];

/// Light stemmer: strips one prefix and one suffix while keeping at least 3 letters.
String stemToken(String token) {
  var t = token;
  for (final p in _prefixes) {
    final minLeft = p.length == 1 ? 4 : 3;
    if (t.startsWith(p) && t.length - p.length >= minLeft) {
      t = t.substring(p.length);
      break;
    }
  }
  for (final s in _suffixes) {
    if (t.endsWith(s) && t.length - s.length >= (s.length == 1 ? 4 : 3)) {
      t = t.substring(0, t.length - s.length);
      break;
    }
  }
  return t;
}

/// Topic groups: every word in a group also finds the others. These are only
/// search aliases (which words a person might type for one topic); they are not
/// rulings and not translations of the text.
const searchAliasGroups = <List<String>>[
  ['ربا', 'ربو', 'ربوا', 'فايده', 'فوايد', 'ربوي'],
  ['كذب', 'كاذب', 'زور', 'افتراء', 'بهتان', 'تكذيب'],
  ['نار', 'جهنم', 'سقر', 'جحيم', 'لظي', 'سعير', 'عذاب'],
  ['جنه', 'فردوس', 'نعيم', 'عدن'],
  ['اخره', 'قيامه', 'بعث', 'حشر', 'ساعه', 'نشور', 'حساب'],
  ['قبر', 'قبور', 'برزخ', 'لحد'],
  ['منافق', 'نفاق', 'منافقين', 'منافقات'],
  ['صبر', 'صابر', 'اصبر', 'بلاء', 'ابتلاء'],
  ['توبه', 'استغفار', 'غفران', 'تاب'],
  ['رزق', 'رزقا', 'بركه', 'كسب'],
  ['صلاه', 'صلوات', 'تهجد', 'قيام'],
  ['صيام', 'صوم', 'رمضان', 'صايم'],
  ['زكاه', 'صدقه', 'انفاق', 'احسان'],
  ['حج', 'عمره', 'كعبه', 'مناسك'],
  ['والدين', 'والد', 'ابوين', 'بر'],
  ['زنا', 'فاحشه', 'فواحش'],
  ['خمر', 'مسكر', 'ميسر'],
  ['غيبه', 'نميمه', 'همز', 'لمز'],
  ['حسد', 'حاسد', 'عين'],
  ['شيطان', 'ابليس', 'وسواس'],
  ['موت', 'وفاه', 'احتضار', 'سكرات'],
  ['يتيم', 'ايتام', 'كفاله'],
  ['نكاح', 'زواج', 'زوج', 'مصاهره'],
  ['طلاق', 'فراق', 'عده'],
  ['ظلم', 'ظالم', 'مظلوم', 'جور'],
  ['علم', 'تعلم', 'طلب', 'فقه'],
];

/// Words that describe the request, not the topic ("ayat about ...").
const _queryStopWords = {
  'عن', 'في', 'من', 'على', 'الي', 'ما', 'هل', 'ان', 'ايه', 'ايات', 'اية', 'آيات', 'حديث', 'احاديث', 'عند', 'هذا', 'هذه',
  'كل', 'لا', 'مع', 'او', 'يا', 'اللي', 'ده', 'دي', 'عايز', 'اريد', 'ابحث', 'قرآن', 'القران', 'قران', 'اللى',
};

/// Alef-less skeleton: the Uthmani and everyday spellings differ in medial alefs.
String _skeleton(String s) => s.isEmpty ? s : s[0] + s.substring(1).replaceAll('\u0627', '');

class SearchDoc {
  const SearchDoc({required this.id, required this.text, this.boost = 1.0});
  final String id;

  /// Display text (with diacritics). Normalised inside the index.
  final String text;

  /// Titles and chapter headings can be boosted.
  final double boost;
}

class SearchHit {
  const SearchHit(this.doc, this.score);
  final SearchDoc doc;
  final double score;
}

class SmartSearchIndex {
  SmartSearchIndex(this.docs) {
    for (var i = 0; i < docs.length; i++) {
      final tokens = normalizeForSearch(docs[i].text).split(' ').where((t) => t.isNotEmpty).toList();
      _lengths.add(tokens.length);
      _totalLength += tokens.length;
      final seen = <String, int>{};
      for (final t in tokens) {
        _vocab[t] = (_vocab[t] ?? 0) + 1;
        final s = stemToken(t);
        seen[s] = (seen[s] ?? 0) + 1;
      }
      seen.forEach((stem, tf) {
        (_postings[stem] ??= []).add(MapEntry(i, tf));
      });
    }
    _avgLength = docs.isEmpty ? 1 : _totalLength / docs.length;
    for (final stem in _postings.keys) {
      (_stemsByLength[stem.length] ??= []).add(stem);
      (_bySkeleton[_skeleton(stem)] ??= []).add(stem);
    }
    for (final group in searchAliasGroups) {
      final stems = group.map((w) => stemToken(normalizeForSearch(w))).toSet();
      for (final s in stems) {
        (_aliases[s] ??= {}).addAll(stems.where((o) => o != s));
      }
    }
  }

  final List<SearchDoc> docs;
  final List<int> _lengths = [];
  int _totalLength = 0;
  double _avgLength = 1;
  final Map<String, int> _vocab = {};
  final Map<String, List<MapEntry<int, int>>> _postings = {};
  final Map<int, List<String>> _stemsByLength = {};
  final Map<String, Set<String>> _aliases = {};
  final Map<String, List<String>> _bySkeleton = {};

  int get vocabularySize => _vocab.length;

  double _idf(int df) => math.log(1 + (docs.length - df + .5) / (df + .5));

  /// Expands one query stem to {stem: weight}: exact 1.0, spelling variants 0.6,
  /// topic aliases 0.35, near misspellings 0.4 (edit distance 1 for 4+ letters, 2 for 7+ letters).
  Map<String, double> _expand(String stem) {
    final out = <String, double>{};
    if (_postings.containsKey(stem)) out[stem] = 1.0;
    for (final a in _aliases[stem] ?? const <String>{}) {
      if (_postings.containsKey(a)) out[a] = math.max(out[a] ?? 0, .35);
    }
    if (stem.length >= 4) {
      for (final other in _bySkeleton[_skeleton(stem)] ?? const <String>[]) {
        if (other != stem && other.length >= 4) out[other] = math.max(out[other] ?? 0, .6);
      }
    }
    final maxEdit = stem.length >= 7 ? 2 : (stem.length >= 4 ? 1 : 0);
    if (maxEdit > 0 && out.isEmpty) {
      for (var len = stem.length - maxEdit; len <= stem.length + maxEdit; len++) {
        for (final cand in _stemsByLength[len] ?? const <String>[]) {
          if (_withinEdits(stem, cand, maxEdit)) out[cand] = math.max(out[cand] ?? 0, .4);
        }
      }
    }
    return out;
  }

  List<SearchHit> search(String query, {int limit = 50}) {
    final qTokens = normalizeForSearch(query).split(' ').where((t) => t.isNotEmpty).toList();
    final stems = <String>[];
    final content = qTokens.where((t) => !_queryStopWords.contains(t)).toList();
    for (final t in content.isEmpty ? qTokens : content) {
      final s = stemToken(t);
      if (s.length >= 2 && !stems.contains(s)) stems.add(s);
    }
    if (stems.isEmpty) return const [];
    final scores = <int, double>{};
    final matched = <int, int>{};
    for (final stem in stems) {
      final expansion = _expand(stem);
      final perDoc = <int, double>{};
      expansion.forEach((term, weight) {
        final postings = _postings[term]!;
        final idf = _idf(postings.length);
        for (final p in postings) {
          final len = _lengths[p.key];
          final tf = p.value.toDouble();
          final bm = idf * (tf * 2.2) / (tf + 1.2 * (1 - .75 + .75 * len / _avgLength));
          final v = bm * weight;
          if (v > (perDoc[p.key] ?? 0)) perDoc[p.key] = v;
        }
      });
      perDoc.forEach((doc, v) {
        scores[doc] = (scores[doc] ?? 0) + v;
        matched[doc] = (matched[doc] ?? 0) + 1;
      });
    }
    // Keep documents that match at least half of the query words; words matched
    // count most, so a misspelt extra word cannot hide good results.
    final need = (stems.length / 2).ceil();
    final hits = <SearchHit>[];
    scores.forEach((doc, score) {
      final m = matched[doc]!;
      if (m < need) return;
      hits.add(SearchHit(docs[doc], score * (0.6 + 0.4 * m / stems.length) * docs[doc].boost));
    });
    hits.sort((a, b) => b.score.compareTo(a.score));
    return hits.length > limit ? hits.sublist(0, limit) : hits;
  }

  /// "Did you mean": for each query word that is not in the corpus, the most
  /// frequent corpus word within 1-2 edits. Returns null when nothing to fix.
  String? didYouMean(String query) {
    final tokens = normalizeForSearch(query).split(' ').where((t) => t.isNotEmpty).toList();
    var changed = false;
    final fixed = <String>[];
    for (final t in tokens) {
      if (_vocab.containsKey(t) || _postings.containsKey(stemToken(t)) || _aliases.containsKey(stemToken(t)) || t.length < 4) {
        fixed.add(t);
        continue;
      }
      final maxEdit = t.length >= 7 ? 2 : 1;
      String? best;
      var bestCount = 0;
      var bestDist = 99;
      for (var len = t.length - maxEdit; len <= t.length + maxEdit; len++) {
        for (final entry in _vocab.entries) {
          if (entry.key.length != len) continue;
          final d = _editDistance(t, entry.key, maxEdit);
          if (d <= maxEdit && (d < bestDist || (d == bestDist && entry.value > bestCount))) {
            best = entry.key;
            bestCount = entry.value;
            bestDist = d;
          }
        }
      }
      if (best != null) {
        fixed.add(best);
        changed = true;
      } else {
        fixed.add(t);
      }
    }
    return changed ? fixed.join(' ') : null;
  }
}

bool _withinEdits(String a, String b, int max) => _editDistance(a, b, max) <= max;

/// Levenshtein with early exit; returns max+1 when the distance exceeds [max].
int _editDistance(String a, String b, int max) {
  if ((a.length - b.length).abs() > max) return max + 1;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    cur[0] = i;
    var rowMin = cur[0];
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      cur[j] = math.min(math.min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
      if (cur[j] < rowMin) rowMin = cur[j];
    }
    if (rowMin > max) return max + 1;
    prev = cur;
  }
  return prev[b.length];
}
