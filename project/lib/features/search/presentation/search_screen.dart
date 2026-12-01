import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../quran/presentation/quran_screen.dart';
import '../../athkar/presentation/athkar_screen.dart';
import '../domain/arabic_search_normalizer.dart';
import '../engine/smart_search.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.initialQuery});

  /// When set, the search runs as soon as the screen opens.
  final String? initialQuery;
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchEntry {
  const _SearchEntry(this.normalized, this.display, {this.verseKey, this.initialTabIndex = 0});
  final String normalized;
  final String display;
  final String? verseKey;
  final int initialTabIndex;
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  Future<void>? _catalogLoad;
  List<_SearchEntry> _quranCatalog = const [], _hadithCatalog = const [], _athkarCatalog = const [], _tafsirCatalog = const [];
  List<_SearchEntry> _quran = const [], _hadith = const [], _athkar = const [], _tafsir = const [];
  SmartSearchIndex? _quranIdx, _hadithIdx, _athkarIdx, _tafsirIdx;
  List<String> _suggestions = const [];
  List<_SearchEntry> _near = const [];
  int _requestId = 0;
  bool _loading = false, _hasSearched = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialQuery?.trim();
    if (initial != null && initial.isNotEmpty) {
      _controller.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) => _search(initial));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadCatalogs() {
    return _catalogLoad ??= _readCatalogs();
  }

  Future<void> _readCatalogs() async {
    final db = ref.read(appDatabaseProvider);
    final quran = await db.select(db.quranAyahs).get();
    final hadith = await (db.select(db.hadithCatalog)
          ..where((r) => r.verificationStatus.isIn(['approved', 'review_pending']))).get();
    final athkar = await (db.select(db.athkarCatalog)
          ..where((r) => r.verificationStatus.equals('approved'))).get();
    final tafsir = await db.select(db.quranTafsirEntries).get();
    _quranCatalog = quran.map((r) => _SearchEntry(
      normalizeSearchText(r.searchText),
      '${r.verseKey} · ${r.textUthmani}',
      verseKey: r.verseKey,
    )).toList(growable: false);
    _hadithCatalog = hadith.map((r) => _SearchEntry(
      normalizeSearchText('${r.arabicText} ${r.topic} ${r.hadithId} ${r.narrator} ${r.collectionReference} ${r.grade}'),
      '${r.arabicText}\n${r.topic}\n${r.narrator} · ${r.collectionReference} · ${r.grade}',
      initialTabIndex: r.sourceId == 'sahih_muslim_fawaz_api_v1' ? 3 : (r.topic.startsWith('سنة نبوية:') || r.topic.startsWith('أدب نبوي:') ? 5 : (r.topic.startsWith('فضل الذكر') ? 6 : 4)),
    )).toList(growable: false);
    _athkarCatalog = athkar.map((r) => _SearchEntry(
      normalizeSearchText('${r.title} ${r.arabicText} ${r.sourceReference} ${r.virtue ?? ''}'),
      '${r.title}\n${r.arabicText}\n${r.sourceReference}',
      initialTabIndex: r.category == 'morning' ? 0 : (r.category == 'evening' ? 1 : 2),
    )).toList(growable: false);
    _tafsirCatalog = tafsir.map((r) => _SearchEntry(
      normalizeSearchText('${r.tafsirName} ${r.tafsirContent}'),
      '${r.tafsirName} · ${r.verseKey}\n${_snippet(r.tafsirContent)}',
      verseKey: r.verseKey,
    )).toList(growable: false);
    // Smart index: stemming, topic aliases, fuzzy spelling. Built once.
    SmartSearchIndex build(List<_SearchEntry> list) => SmartSearchIndex([
          for (var i = 0; i < list.length; i++) SearchDoc(id: '$i', text: list[i].display),
        ]);
    _quranIdx = build(_quranCatalog);
    _hadithIdx = build(_hadithCatalog);
    _athkarIdx = build(_athkarCatalog);
    _tafsirIdx = build(_tafsirCatalog);
  }

  String _snippet(String value) {
    final normalized = value.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return normalized.length <= 280 ? normalized : '${normalized.substring(0, 280)}…';
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => _search(value));
  }

  Future<void> _search(String value) async {
    final query = normalizeSearchText(value);
    final requestId = ++_requestId;
    if (query.isEmpty) {
      if (!mounted) return;
      setState(() {
        _quran = []; _hadith = []; _athkar = []; _tafsir = [];
        _loading = false; _hasSearched = false;
      });
      return;
    }

    setState(() => _loading = true);
    try {
      // Load approved and review-pending offline catalogs once; subsequent keystrokes
      // filter the in-memory index instead of repeatedly reading SQLite.
      await _loadCatalogs();
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _quran = _matches(_quranCatalog, query, _quranIdx, value);
        _hadith = _matches(_hadithCatalog, query, _hadithIdx, value);
        _athkar = _matches(_athkarCatalog, query, _athkarIdx, value);
        _tafsir = _matches(_tafsirCatalog, query, _tafsirIdx, value);
        final total = _quran.length + _hadith.length + _athkar.length + _tafsir.length;
        // "Did you mean": several corrected spellings, from the Quran words first,
        // then the hadith words. Shown whenever results are few, never an empty page.
        _suggestions = const [];
        _near = const [];
        if (total < 6) {
          final all = <String>[
            ...?_quranIdx?.suggestions(value, max: 4),
            ...?_hadithIdx?.suggestions(value, max: 3),
          ];
          _suggestions = all.toSet().take(5).toList();
        }
        if (_quran.length < 2 && _quranIdx != null) {
          // Nearest ayat by letter triples: finds an ayah typed with mistakes.
          final shown = _quran.toSet();
          _near = [
            for (final hit in _quranIdx!.nearestDocs(value, limit: 5, minScore: total == 0 ? .12 : .25))
              if (!shown.contains(_quranCatalog[int.parse(hit.doc.id)])) _quranCatalog[int.parse(hit.doc.id)],
          ];
        }
        _hasSearched = true;
      });
    } catch (_) {
      if (mounted && requestId == _requestId) {
        // Permit retry after a transient database/read failure.
        _catalogLoad = null;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(appText(context, 'تعذر البحث في المحتوى المحلي.', 'Could not search local content.')),
        ));
      }
    } finally {
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    }
  }

  /// Exact word matches first (all words present), then smart matches
  /// (stems, topic aliases, near spellings) ranked by relevance.
  List<_SearchEntry> _matches(List<_SearchEntry> catalog, String query, SmartSearchIndex? index, String rawQuery) {
    final tokens = searchTokens(query);
    final exact = catalog.where((entry) => searchTextMatches(entry.normalized, tokens)).take(30).toList();
    if (index == null) return exact;
    final seen = exact.toSet();
    final merged = [...exact];
    for (final hit in index.search(rawQuery, limit: 40)) {
      final entry = catalog[int.parse(hit.doc.id)];
      if (seen.add(entry)) merged.add(entry);
      if (merged.length >= 40) break;
    }
    return merged;
  }

  Future<void> _openEntry(_SearchEntry entry) async {
    if (entry.verseKey != null) {
      final parts = entry.verseKey!.split(':');
      if (parts.length == 2) {
        final chapter = int.tryParse(parts.first);
        if (chapter != null && mounted) {
          await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => QuranReaderScreen(chapterNumber: chapter, initialVerseKey: entry.verseKey!),
          ));
        }
      }
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AthkarScreen(initialQuery: _controller.text, initialTabIndex: entry.initialTabIndex),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'البحث الذكي' : 'Smart search')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _controller,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: (value) { _debounce?.cancel(); _search(value); },
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: ar ? 'ابحث في القرآن والتفسير والأحاديث والأذكار' : 'Search Quran, tafsir, hadith and athkar',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _debounce?.cancel();
                _controller.clear();
                _search('');
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_loading) const LinearProgressIndicator(),
        if (!_hasSearched && !_loading) ...[
          Text(ar ? 'جرّب البحث عن:' : 'Try searching for:',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final q in const ['الربا', 'الكذب', 'نار جهنم', 'القبر', 'المنافقين', 'الصبر', 'الاستغفار', 'يوم القيامة'])
              ActionChip(
                label: Text(q),
                onPressed: () {
                  _controller.text = q;
                  _controller.selection = TextSelection.collapsed(offset: q.length);
                  _debounce?.cancel();
                  _search(q);
                },
              ),
          ]),
        ],
        if (_hasSearched && _suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(ar ? 'هل تقصد:' : 'Did you mean:', style: Theme.of(context).textTheme.labelLarge),
              for (final suggestion in _suggestions)
                ActionChip(
                  avatar: const Icon(Icons.auto_fix_high_rounded, size: 16),
                  label: Text(suggestion),
                  onPressed: () {
                    _controller.text = suggestion;
                    _controller.selection = TextSelection.collapsed(offset: suggestion.length);
                    _debounce?.cancel();
                    _search(suggestion);
                  },
                ),
            ]),
          ),
        if (_hasSearched && _quran.isEmpty && _hadith.isEmpty && _athkar.isEmpty && _tafsir.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              ar
                  ? 'لا نتائج مطابقة تمامًا. شاهد الاقتراحات أعلاه، أو جرّب كلمة واحدة أو كلمات أقل، فالبحث يتجاهل التشكيل والهمزات. الأذكار والأحاديث تظهر فقط ما هو متاح في مكتبة التطبيق.'
                  : 'No results. Try fewer or single words; search ignores diacritics and hamza forms.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        if (_hasSearched) ...[
          _section(ar ? 'القرآن الكريم' : 'Quran', _quran),
          if (_near.isNotEmpty) _section(ar ? 'أقرب الآيات لما كتبته' : 'Closest ayat to what you typed', _near),
          _section(ar ? 'الأحاديث' : 'Hadith', _hadith),
          _section(ar ? 'الأذكار والأدعية' : 'Athkar & duas', _athkar),
          _section(ar ? 'التفسير المحفوظ' : 'Saved tafsir', _tafsir),
        ],
      ]),
    );
  }

  Widget _section(String title, List<_SearchEntry> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 16),
      Text('$title (${rows.length}${rows.length >= 40 ? '+' : ''})', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      if (rows.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            AppStrings.of(context).isArabic ? 'لا توجد نتائج في هذا القسم.' : 'No results in this section.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        )
      else
        ...rows.map((entry) => Card(
          child: ListTile(
            title: Text(entry.display, textDirection: TextDirection.rtl, maxLines: 4, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.open_in_new_rounded),
            onTap: () => _openEntry(entry),
          ),
        )),
    ],
  );
}
