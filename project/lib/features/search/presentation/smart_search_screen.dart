import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/app_database.dart';
import '../../../core/localization/app_strings.dart';
import '../../quran/data/quran_repository.dart';
import '../../quran/presentation/quran_providers.dart';

class SmartSearchScreen extends ConsumerStatefulWidget {
  const SmartSearchScreen({super.key});
  @override
  ConsumerState<SmartSearchScreen> createState() => _SmartSearchScreenState();
}

class _SmartSearchScreenState extends ConsumerState<SmartSearchScreen> {
  final _controller = TextEditingController();
  bool _busy = false;
  bool _quranPendingReview = false;
  String _query = '';
  List<AthkarCatalogData> _athkar = [];
  List<HadithCatalogData> _hadith = [];
  List<QuranAyah> _ayahs = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _normalize(String input) => input
      .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
      .replaceAll(RegExp('[إأآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .trim();

  Future<void> _search(String raw) async {
    final query = _normalize(raw);
    if (query.length < 2) {
      setState(() { _query = query; _athkar = []; _hadith = []; _ayahs = []; });
      return;
    }
    setState(() { _busy = true; _query = raw.trim(); });
    try {
      final db = ref.read(appDatabaseProvider);
      final results = await Future.wait([
        (db.select(db.athkarCatalog)
          ..where((t) => t.verificationStatus.equals('approved'))
          ..limit(500)).get(),
        (db.select(db.hadithCatalog)
          ..where((t) => t.verificationStatus.equals('approved'))
          ..limit(500)).get(),
        ref.read(quranRepositoryProvider).search(raw, limit: 60),
      ]);
      if (!mounted) return;
      final athkar = results[0] as List<AthkarCatalogData>;
      final hadith = results[1] as List<HadithCatalogData>;
      var quranAyahs = results[2] as List<QuranAyah>;
      var pendingReview = false;
      if (quranAyahs.isEmpty) {
        quranAyahs = await ref.read(quranRepositoryProvider).searchPendingReview(raw, limit: 60);
        pendingReview = quranAyahs.isNotEmpty;
      }
      if (!mounted) return;
      setState(() {
        _quranPendingReview = pendingReview;
        _athkar = athkar.where((item) =>
          _normalize('${item.arabicText} ${item.title} ${item.virtue ?? ''}').contains(query)).take(40).toList();
        _hadith = hadith.where((item) =>
          _normalize(item.arabicText).contains(query)).take(40).toList();
        _ayahs = quranAyahs;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إكمال البحث المحلي.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final total = _athkar.length + _hadith.length + _ayahs.length;
    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'البحث الذكي', 'Smart search'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(appText(context, 'ابحث في القرآن والأذكار والأدعية والأحاديث المعتمدة من مكان واحد.', 'Search Quran, adhkar, duas and approved hadith from one place.'), style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            onSubmitted: _search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.manage_search_rounded),
              hintText: appText(context, 'اكتب كلمة أو عبارة...', 'Enter a word or phrase...'),
              suffixIcon: IconButton(icon: const Icon(Icons.search_rounded), onPressed: () => _search(_controller.text)),
            ),
          ),
          const SizedBox(height: 12),
          if (_busy) const LinearProgressIndicator(),
          if (_query.isNotEmpty && !_busy)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(ar ? 'نتائج البحث عن «$_query» · $total نتيجة' : 'Results for “$_query” · $total matches', style: Theme.of(context).textTheme.titleSmall),
            ),
          if (_query.isEmpty)
            _hint(context, 'ابحث بكلمات مثل: الصبر، الرحمة، سبحان الله، أو جزء من آية.', 'Try words like patience, mercy, Subhan Allah, or part of a verse.'),
          if (_query.isNotEmpty && !_busy && total == 0)
            _hint(context, 'لا توجد نتائج في المحتوى المحلي المعتمد. قد لا يكون المصحف متاحًا حتى اكتمال المراجعة التحريرية.', 'No matches in approved offline content. Quran search remains unavailable until its editorial release gate is complete.'),
          if (_ayahs.isNotEmpty) ...[
            if (_quranPendingReview) _hint(context, 'هذه النتائج من نسخة نصية قيد المراجعة التحريرية وليست المصحف المعتمد النهائي.', 'These results come from a text copy pending editorial review, not the finally approved Mushaf.'),
            _section(context, _quranPendingReview ? 'آيات من نسخة قيد المراجعة' : 'آيات القرآن', _quranPendingReview ? 'Quran review preview' : 'Quran verses'),
            ..._ayahs.map((a) => Card(child: ListTile(
              title: Text(a.textUthmani, textAlign: TextAlign.right, style: const TextStyle(fontSize: 21, height: 1.8)),
              subtitle: Text('سورة ${a.chapterNumber} · آية ${a.ayahNumber} · صفحة ${a.pageNumber ?? '—'}'),
            ))),
          ],
          if (_athkar.isNotEmpty) ...[
            _section(context, 'الأذكار والأدعية', 'Adhkar & duas'),
            ..._athkar.map((a) => Card(child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(a.title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(a.arabicText, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, height: 1.8)),
                const SizedBox(height: 6),
                Text(a.sourceReference, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ))),
          ],
          if (_hadith.isNotEmpty) ...[
            _section(context, 'الأحاديث النبوية', 'Prophetic hadith'),
            ..._hadith.map((h) => Card(child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(h.arabicText, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, height: 1.8)),
                const SizedBox(height: 8),
                Text('${h.narrator} · ${h.collectionReference} · ${h.grade}', style: Theme.of(context).textTheme.bodySmall),
              ]),
            ))),
          ],
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String ar, String en) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 18, 0, 6),
    child: Text(appText(context, ar, en), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
  );

  Widget _hint(BuildContext context, String ar, String en) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(18)),
    child: Text(appText(context, ar, en), style: const TextStyle(height: 1.7)),
  );
}
