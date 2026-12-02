// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../quran/presentation/quran_screen.dart';
import '../../athkar/presentation/athkar_screen.dart';
import '../domain/arabic_search_normalizer.dart';
import '../engine/search_worker.dart';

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
  SearchWorker? _worker;
  bool _indexing = false;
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
    _worker?.dispose();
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
      r.searchText,
      '${r.verseKey} · ${r.textUthmani}',
      verseKey: r.verseKey,
    )).toList(growable: false);
    _hadithCatalog = hadith.map((r) => _SearchEntry(
      '${r.arabicText} ${r.topic} ${r.hadithId} ${r.narrator} ${r.collectionReference} ${r.grade}',
      '${r.arabicText}\n${r.topic}\n${r.narrator} · ${r.collectionReference} · ${r.grade}',
      initialTabIndex: r.sourceId == 'sahih_muslim_fawaz_api_v1' ? 3 : (r.topic.startsWith('سنة نبوية:') || r.topic.startsWith('أدب نبوي:') ? 5 : (r.topic.startsWith('فضل الذكر') ? 6 : 4)),
    )).toList(growable: false);
    _athkarCatalog = athkar.map((r) => _SearchEntry(
      '${r.title} ${r.arabicText} ${r.sourceReference} ${r.virtue ?? ''}',
      '${r.title}\n${r.arabicText}\n${r.sourceReference}',
      initialTabIndex: r.category == 'morning' ? 0 : (r.category == 'evening' ? 1 : 2),
    )).toList(growable: false);
    _tafsirCatalog = tafsir.map((r) => _SearchEntry(
      '${r.tafsirName} ${r.tafsirContent}',
      '${r.tafsirName} · ${r.verseKey}\n${_snippet(r.tafsirContent)}',
      verseKey: r.verseKey,
    )).toList(growable: false);
    // Smart index: stemming, topic aliases, fuzzy spelling. Built once, in a
    // background isolate, so the screen stays responsive while it is prepared.
    final sections = [_quranCatalog, _hadithCatalog, _athkarCatalog, _tafsirCatalog];
    _worker?.dispose();
    _worker = await SearchWorker.start([
      for (final list in sections)
        SearchSectionData([for (final e in list) e.normalized], [for (final e in list) e.display]),
    ]);
  }

  String _snippet(String value) {
    final normalized = value.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return normalized.length <= 280 ? normalized : '${normalized.substring(0, 280)}…';
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(value));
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

    setState(() {
      _loading = true;
      _indexing = _worker == null;
    });
    try {
      // Load approved and review-pending offline catalogs once; subsequent keystrokes
      // filter the in-memory index instead of repeatedly reading SQLite.
      await _loadCatalogs();
      if (!mounted || requestId != _requestId) return;
      final answer = await _worker!.query(value);
      if (!mounted || requestId != _requestId) return;
      List<_SearchEntry> pick(List<_SearchEntry> catalog, List<int> rows) => [for (final i in rows) catalog[i]];
      setState(() {
        _quran = pick(_quranCatalog, answer.sections[0]);
        _hadith = pick(_hadithCatalog, answer.sections[1]);
        _athkar = pick(_athkarCatalog, answer.sections[2]);
        _tafsir = pick(_tafsirCatalog, answer.sections[3]);
        _suggestions = answer.suggestions;
        _near = pick(_quranCatalog, answer.near);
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
      if (mounted && requestId == _requestId) setState(() { _loading = false; _indexing = false; });
    }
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
        if (_loading && _indexing)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              ar ? 'جارٍ تجهيز البحث لأول مرة، يستغرق ثوانٍ قليلة...' : 'Preparing search for the first time, a few seconds...',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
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
