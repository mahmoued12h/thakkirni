import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/app_strings.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  bool _loading = false;
  List<String> _quran = const [], _hadith = const [], _athkar = const [];

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  Future<void> _search(String value) async {
    final query = value.trim();
    if (query.isEmpty) {
      setState(() { _quran = []; _hadith = []; _athkar = []; _loading = false; });
      return;
    }
    setState(() => _loading = true);
    final db = ref.read(appDatabaseProvider);
    try {
      final quran = await (db.select(db.quranAyahs)..where((r) => r.searchText.contains(query))..limit(30)).get();
      final hadith = await (db.select(db.hadithCatalog)..where((r) => r.verificationStatus.equals('approved') & r.arabicText.contains(query))..limit(30)).get();
      final athkar = await (db.select(db.athkarCatalog)..where((r) => r.verificationStatus.equals('approved') & r.arabicText.contains(query))..limit(30)).get();
      if (!mounted) return;
      setState(() {
        _quran = quran.map((r) => '${r.verseKey} · ${r.textUthmani}').toList();
        _hadith = hadith.map((r) => '${r.arabicText}\n${r.narrator} · ${r.collectionReference} · ${r.grade}').toList();
        _athkar = athkar.map((r) => '${r.title}\n${r.arabicText}\n${r.sourceReference}').toList();
      });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(appText(context, 'تعذر البحث في المحتوى المحلي.', 'Could not search local content.'))));
    } finally { if (mounted) setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(ar ? 'البحث الذكي' : 'Smart search')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: _controller, textInputAction: TextInputAction.search, onSubmitted: _search,
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: ar ? 'ابحث في القرآن والأحاديث والأذكار' : 'Search Quran, hadith and athkar', border: const OutlineInputBorder(), suffixIcon: IconButton(icon: const Icon(Icons.clear), onPressed: () { _controller.clear(); _search(''); }))),
        const SizedBox(height: 12),
        if (_loading) const LinearProgressIndicator(),
        _section(ar ? 'القرآن الكريم' : 'Quran', _quran),
        _section(ar ? 'الأحاديث' : 'Hadith', _hadith),
        _section(ar ? 'الأذكار والأدعية' : 'Athkar & duas', _athkar),
      ]),
    );
  }

  Widget _section(String title, List<String> rows) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const SizedBox(height: 16), Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
    if (rows.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(AppStrings.of(context).isArabic ? 'لا توجد نتائج في هذا القسم.' : 'No results in this section.', style: Theme.of(context).textTheme.bodySmall))
    else ...rows.map((r) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(r, textDirection: TextDirection.rtl)))),
  ]);
}
