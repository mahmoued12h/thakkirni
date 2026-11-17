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

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  int _requestId = 0;
  bool _loading = false, _hasSearched = false;
  List<String> _quran = const [], _hadith = const [], _athkar = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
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
    final db = ref.read(appDatabaseProvider);
    try {
      // Fetch reviewed local content and normalize in Dart so Arabic diacritics,
      // tatweel, and common alef/ya variants do not break exact substring matching.
      final quranRows = await db.select(db.quranAyahs).get();
      if (!mounted || requestId != _requestId) return;
      final hadithRows = await (db.select(db.hadithCatalog)
            ..where((r) => r.verificationStatus.equals('approved'))).get();
      if (!mounted || requestId != _requestId) return;
      final athkarRows = await (db.select(db.athkarCatalog)
            ..where((r) => r.verificationStatus.equals('approved'))).get();
      if (!mounted || requestId != _requestId) return;

      setState(() {
        _quran = quranRows
            .where((r) => normalizeSearchText(r.searchText).contains(query))
            .take(30)
            .map((r) => '${r.verseKey} · ${r.textUthmani}')
            .toList();
        _hadith = hadithRows
            .where((r) => normalizeSearchText(r.arabicText).contains(query))
            .take(30)
            .map((r) => '${r.arabicText}\n${r.narrator} · ${r.collectionReference} · ${r.grade}')
            .toList();
        _athkar = athkarRows
            .where((r) => normalizeSearchText('${r.title} ${r.arabicText}').contains(query))
            .take(30)
            .map((r) => '${r.title}\n${r.arabicText}\n${r.sourceReference}')
            .toList();
        _hasSearched = true;
      });
    } catch (_) {
      if (mounted && requestId == _requestId) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(appText(context, 'تعذر البحث في المحتوى المحلي.', 'Could not search local content.')),
        ));
      }
    } finally {
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    }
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
