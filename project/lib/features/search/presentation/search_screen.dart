import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../domain/arabic_search_normalizer.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchEntry {
  const _SearchEntry(this.normalized, this.display);
  final String normalized;
  final String display;
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  Future<void>? _catalogLoad;
  List<_SearchEntry> _quranCatalog = const [], _hadithCatalog = const [], _athkarCatalog = const [];
  List<String> _quran = const [], _hadith = const [], _athkar = const [];
  int _requestId = 0;
  bool _loading = false, _hasSearched = false;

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
    _quranCatalog = quran.map((r) => _SearchEntry(
      normalizeSearchText(r.searchText),
      '${r.verseKey} · ${r.textUthmani}',
    )).toList(growable: false);
    _hadithCatalog = hadith.map((r) => _SearchEntry(
      normalizeSearchText('${r.arabicText} ${r.topic} ${r.hadithId} ${r.narrator} ${r.collectionReference} ${r.grade}'),
      '${r.arabicText}\n${r.topic}\n${r.narrator} · ${r.collectionReference} · ${r.grade}',
    )).toList(growable: false);
    _athkarCatalog = athkar.map((r) => _SearchEntry(
      normalizeSearchText('${r.title} ${r.arabicText} ${r.sourceReference} ${r.virtue ?? ''}'),
      '${r.title}\n${r.arabicText}\n${r.sourceReference}',
    )).toList(growable: false);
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
        _quran = []; _hadith = []; _athkar = [];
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
        _quran = _matches(_quranCatalog, query);
        _hadith = _matches(_hadithCatalog, query);
        _athkar = _matches(_athkarCatalog, query);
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

  List<String> _matches(List<_SearchEntry> catalog, String query) => catalog
      .where((entry) => entry.normalized.contains(query))
      .take(30)
      .map((entry) => entry.display)
      .toList(growable: false);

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
            hintText: ar ? 'ابحث في القرآن والأحاديث والأذكار' : 'Search Quran, hadith and athkar',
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
        if (_hasSearched) ...[
          _section(ar ? 'القرآن الكريم' : 'Quran', _quran),
          _section(ar ? 'الأحاديث' : 'Hadith', _hadith),
          _section(ar ? 'الأذكار والأدعية' : 'Athkar & duas', _athkar),
        ],
      ]),
    );
  }

  Widget _section(String title, List<String> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 16),
      Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      if (rows.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            AppStrings.of(context).isArabic ? 'لا توجد نتائج في هذا القسم.' : 'No results in this section.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        )
      else
        ...rows.map((r) => Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(r, textDirection: TextDirection.rtl),
          ),
        )),
    ],
  );
}
