import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../domain/hafs20_csv_parser.dart';
import '../../../core/localization/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:html/parser.dart' show parseFragment;
import 'package:url_launcher/url_launcher.dart';

import '../data/quran_repository.dart';
import '../domain/quran_tafsir_resource.dart';
import 'quran_providers.dart';

class QuranScreen extends ConsumerStatefulWidget {
  const QuranScreen({super.key});
  @override
  ConsumerState<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends ConsumerState<QuranScreen> {
  final _searchController = TextEditingController();
  Future<List<dynamic>>? _searchFuture;
  int _khatmahDays = 30;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final service = ref.read(quranTafsirServiceProvider);
      if (service == null) return;
      try {
        await service.syncSelectedIfDue();
      } catch (_) {
        // Keep the last successful offline copy available during outages.
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chapters = ref.watch(quranChaptersProvider);
    final position = ref.watch(quranReadingPositionProvider);
    final bookmarks = ref.watch(quranBookmarksProvider);
    final repository = ref.watch(quranRepositoryProvider);

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(appText(context, 'المصحف الشريف', 'The Holy Quran'), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text('قراءة موثوقة، وحفظ تلقائي لموضعك، واستخدام دون إنترنت بعد تثبيت حزمة المصحف المعتمدة.', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 16),
        _buildSearch(repository),
        if (_searchFuture != null) _searchResults(context),
        const SizedBox(height: 12),
        position.when(
          data: (saved) => Card(
            child: ListTile(
              leading: const Icon(Icons.menu_book_rounded),
              title: Text(appText(context, 'متابعة القراءة', 'Continue reading')),
              subtitle: Text(saved == null ? 'لم يتم حفظ موضع قراءة بعد' : 'آخر موضع محفوظ: ${saved.verseKey}'),
              trailing: const Icon(Icons.chevron_left),
              onTap: saved == null ? null : () => _openChapter(context, saved.verseKey.split(':').first, saved.verseKey),
            ),
          ),
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const Text('تعذر قراءة موضعك المحفوظ.'),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.flag_rounded),
            title: Text(appText(context, 'حاسبة ومنظم الختمة', 'Quran completion planner')),
            subtitle: Text('خطة $_khatmahDays يومًا · ${_pagesPerDay(_khatmahDays)} صفحة يوميًا · ${(_pagesPerDay(_khatmahDays) / 5).ceil()} بعد كل صلاة تقريبًا'),
            trailing: const Icon(Icons.chevron_left),
            onTap: _showKhatmahDialog,
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: Text(appText(context, 'السور', 'Surahs'), style: Theme.of(context).textTheme.titleLarge)),
          const Text('١١٤ سورة'),
        ]),
        const SizedBox(height: 8),
        chapters.when(
          data: (items) => items.isEmpty
              ? _emptyVerifiedContent(context)
              : Column(children: items.map((chapter) => Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${chapter.chapterNumber}')),
                    title: Text(chapter.arabicName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${chapter.versesCount} آية · ${chapter.revelationPlace == 'makkah' ? 'مكية' : 'مدنية'}'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => _openChapter(context, '${chapter.chapterNumber}', '${chapter.chapterNumber}:1'),
                  ),
                )).toList()),
          loading: () => const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator())),
          error: (_, __) => const Text('تعذر تحميل قائمة السور من قاعدة البيانات المحلية.'),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.auto_stories_rounded),
            title: const Text('معاينة المصحف العثماني الكامل · ٦٠٤ صفحات'),
            subtitle: const Text('نص تنزيل الكامل متاح للقراءة التجريبية بعد فحص البصمة؛ الاعتماد التحريري النهائي ما زال مطلوبًا.'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const PendingTanzilReviewScreen(),
            )),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: const Text('مراجعة نسخة حفص 20 كاملة'),
            subtitle: const Text('6236 آية مرقمة · النص والخط المتوافقان من الحزمة نفسها'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const _Hafs20PreviewScreen(),
            )),
          ),
        ),
        const SizedBox(height: 16),
        Text(appText(context, 'علاماتي المرجعية', 'My bookmarks'), style: Theme.of(context).textTheme.titleLarge),
        bookmarks.when(
          data: (items) => items.isEmpty
              ? const ListTile(leading: Icon(Icons.bookmark_border), title: Text('لا توجد علامات مرجعية بعد'))
              : Column(children: items.map((item) => ListTile(
                  leading: const Icon(Icons.bookmark),
                  title: Text('سورة ${item.surahNumber} · آية ${item.ayahNumber}'),
                  subtitle: item.label == null ? null : Text(item.label!),
                  onTap: () => _openChapter(context, '${item.surahNumber}', '${item.surahNumber}:${item.ayahNumber}'),
                )).toList()),
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => const Text('تعذر تحميل العلامات المرجعية.'),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('مصدر نص القرآن'),
            subtitle: const Text('مشروع تنزيل · النص العثماني الإصدار 1.1 · رخصة CC BY 3.0'),
            trailing: const Icon(Icons.open_in_new),
            onTap: () => launchUrl(
              Uri.parse('https://tanzil.net'),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearch(QuranRepository repository) => TextField(
    controller: _searchController,
    textInputAction: TextInputAction.search,
    onSubmitted: (value) => setState(() => _searchFuture = repository.search(value)),
    decoration: InputDecoration(
      prefixIcon: const Icon(Icons.search),
      hintText: appText(context, 'ابحث في آيات القرآن', 'Search Quran verses'),
      border: const OutlineInputBorder(),
      suffixIcon: IconButton(
        tooltip: appText(context, 'مسح البحث', 'Clear search'),
        onPressed: () => setState(() { _searchController.clear(); _searchFuture = null; }),
        icon: const Icon(Icons.close),
      ),
    ),
  );

  Widget _searchResults(BuildContext context) => FutureBuilder<List<dynamic>>(
    future: _searchFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(padding: EdgeInsets.all(16), child: LinearProgressIndicator());
      }
      if (snapshot.hasError) return const Text('تعذر تنفيذ البحث في المصحف المحلي.');
      final results = snapshot.data ?? const [];
      if (results.isEmpty) return const ListTile(leading: Icon(Icons.search_off), title: Text('لا توجد نتائج مطابقة.'));
      return Card(child: Column(children: results.map((ayah) => ListTile(
        title: Text(ayah.textUthmani, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right),
        subtitle: Text('سورة ${ayah.chapterNumber} · آية ${ayah.ayahNumber}'),
        onTap: () => _openChapter(context, '${ayah.chapterNumber}', ayah.verseKey),
      )).toList()));
    },
  );

  Widget _emptyVerifiedContent(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: const Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.verified_user_outlined),
            SizedBox(width: 8),
            Expanded(child: Text('مصحف حفص المعتمد قيد التجهيز', style: TextStyle(fontWeight: FontWeight.bold))),
          ]),
          SizedBox(height: 8),
          Text(
            'سيُتاح المصحف بعد دمج حزمة حفص الرسمية من مجمع الملك فهد لطباعة المصحف الشريف، '
            'والتحقق من النص والصفحات والبيانات الوصفية، ثم استكمال المراجعة التحريرية. '
            'لن نعرض نصًا تجريبيًا أو نستبدل المصدر المعتمد بملفات قديمة.',
          ),
        ],
      ),
    ),
  );

  int _pagesPerDay(int days) => days <= 0 ? 0 : (604 / days).ceil();

  void _showKhatmahDialog() {
    final controller = TextEditingController(text: '$_khatmahDays');
    showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('حاسبة الختمة'),
      content: TextField(controller: controller, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد الأيام')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
        FilledButton(onPressed: () {
          final days = int.tryParse(controller.text);
          if (days == null || days < 1 || days > 3650) return;
          setState(() => _khatmahDays = days);
          Navigator.pop(dialogContext);
        }, child: const Text('حفظ الخطة')),
      ],
    )).whenComplete(controller.dispose);
  }

  Future<void> _openChapter(BuildContext context, String chapterNumber, String verseKey) async {
    final number = int.tryParse(chapterNumber);
    if (number == null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => QuranReaderScreen(chapterNumber: number, initialVerseKey: verseKey),
    ));
  }
}

class QuranReaderScreen extends ConsumerStatefulWidget {
  const QuranReaderScreen({super.key, required this.chapterNumber, required this.initialVerseKey});
  final int chapterNumber;
  final String initialVerseKey;

  @override
  ConsumerState<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {
  double _fontSize = 27;
  int _currentPage = 1;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Restore the requested verse/page first. Tafsir is optional and must not block reading.
      final ayah = await ref.read(quranRepositoryProvider).getAyahByVerseKey(widget.initialVerseKey);
      if (!mounted) return;
      if (ayah?.pageNumber != null) {
        final page = ayah!.pageNumber!;
        setState(() => _currentPage = page);
        _pageController.jumpToPage(page - 1);
      }
      final service = ref.read(quranTafsirServiceProvider);
      if (service != null) {
        try {
          await service.syncSelectedIfDue();
        } catch (_) {
          // Keep the last successful offline copy available.
        }
      }
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _showTafsir(
    BuildContext context,
    QuranRepository repository,
    String verseKey,
    int chapterNumber,
  ) async {
    final entries = await repository.getTafsir(verseKey);
    if (!mounted) return;
    if (entries.isEmpty) {
      final service = ref.read(quranTafsirServiceProvider);
      if (service == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خدمة التفسير تحتاج إعداد عنوان الخادم الآمن أولًا.')),
        );
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('اختيار التفسير ومزامنته'),
          content: SizedBox(
            width: double.maxFinite,
            child: FutureBuilder<List<QuranTafsirResource>>(
              future: service.getArabicResources(),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
                }
                if (snapshot.hasError) return const Text('تعذر جلب قائمة التفاسير. تحقق من اتصال الإنترنت والخادم.');
                final resources = snapshot.data ?? const [];
                if (resources.isEmpty) return const Text('لا توجد موارد تفسير عربية متاحة من المصدر.');
                return ListView(shrinkWrap: true, children: resources.map((resource) => ListTile(
                  title: Text(resource.name),
                  subtitle: resource.authorName == null ? null : Text(resource.authorName!),
                  trailing: const Icon(Icons.sync_rounded),
                  onTap: () async {
                    Navigator.pop(dialogContext);
                    try {
                      await service.syncResource(resource);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('تمت مزامنة تفسير ${resource.name} وحفظه للاستخدام دون إنترنت.')),
                      );
                      await _showTafsir(context, repository, verseKey, chapterNumber);
                    } catch (_) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تعذر تحميل التفسير أو التحقق من مطابقته للآيات.')),
                      );
                    }
                  },
                )).toList());
              },
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق'))],
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(shrinkWrap: true, children: entries.map((entry) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(entry.tafsirName, style: Theme.of(sheetContext).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(_plainTafsirText(entry.tafsirContent), textAlign: TextAlign.justify),
            const SizedBox(height: 6),
            const Text('مصدر البيانات: Quran Foundation · تُعرض النسخة وفق مورد التفسير المختار.', style: TextStyle(fontSize: 11)),
          ]),
        )).toList()),
      )),
    );
  }

  String _plainTafsirText(String htmlText) => parseFragment(htmlText).text ?? htmlText;

  Future<void> _showPageJumpDialog() async {
    final controller = TextEditingController(text: '$_currentPage');
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('الانتقال إلى صفحة'),
        content: TextField(controller: controller, autofocus: true, keyboardType: TextInputType.number, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'رقم الصفحة', helperText: 'أدخل رقمًا من ١ إلى ٦٠٤')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () { final page = int.tryParse(controller.text.trim()); if (page != null && page >= 1 && page <= 604) Navigator.pop(dialogContext, page); }, child: const Text('انتقال')),
        ],
      ),
    );
    controller.dispose();
    if (selected == null || !mounted) return;
    _pageController.jumpToPage(selected - 1);
  }

  Future<void> _showSurahIndex() async {
    final chapters = await ref.read(quranChaptersProvider.future);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true, showDragHandle: true,
      builder: (sheetContext) => SafeArea(child: SizedBox(
        height: MediaQuery.of(sheetContext).size.height * 0.72,
        child: ListView.builder(
          itemCount: chapters.length,
          itemBuilder: (context, index) {
            final chapter = chapters[index];
            return ListTile(
              leading: CircleAvatar(child: Text('${chapter.chapterNumber}')),
              title: Text(chapter.arabicName, textDirection: TextDirection.rtl),
              subtitle: Text('${chapter.versesCount} آية · ${chapter.revelationPlace == 'makkah' ? 'مكية' : 'مدنية'}'),
              onTap: () async {
                Navigator.pop(sheetContext);
                final ayah = await ref.read(quranRepositoryProvider).getAyahByVerseKey('${chapter.chapterNumber}:1');
                if (!mounted || ayah?.pageNumber == null) return;
                _pageController.jumpToPage(ayah!.pageNumber! - 1);
              },
            );
          },
        ),
      )),
    );
  }

  Future<void> _showSavedBookmarks() async {
    final bookmarks = await ref.read(quranRepositoryProvider).watchBookmarks().first;
    if (!mounted) return;
    if (bookmarks.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا توجد علامات مرجعية محفوظة بعد.'))); return; }
    await showModalBottomSheet<void>(
      context: context, showDragHandle: true,
      builder: (sheetContext) => SafeArea(child: ListView(
        shrinkWrap: true,
        children: bookmarks.map((bookmark) => ListTile(
          leading: const Icon(Icons.bookmark_outline),
          title: Text('سورة ${bookmark.surahNumber} · آية ${bookmark.ayahNumber}'),
          subtitle: bookmark.label == null ? null : Text(bookmark.label!),
          onTap: () async {
            Navigator.pop(sheetContext);
            final ayah = await ref.read(quranRepositoryProvider).getAyahByVerseKey('${bookmark.surahNumber}:${bookmark.ayahNumber}');
            if (!mounted || ayah?.pageNumber == null) return;
            _pageController.jumpToPage(ayah!.pageNumber! - 1);
          },
        )).toList(),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(quranRepositoryProvider);
    ref.watch(quranTafsirServiceProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text('المصحف الشريف · صفحة $_currentPage'),
        actions: [
          IconButton(tooltip: 'الفهرس', onPressed: _showSurahIndex, icon: const Icon(Icons.list_alt_rounded)),
          IconButton(tooltip: 'العلامات المرجعية', onPressed: _showSavedBookmarks, icon: const Icon(Icons.bookmarks_outlined)),
          IconButton(tooltip: 'الانتقال إلى صفحة', onPressed: _showPageJumpDialog, icon: const Icon(Icons.find_in_page_outlined)),
          IconButton(
            tooltip: 'الصفحة السابقة',
            onPressed: _currentPage > 1 ? () => _pageController.previousPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut) : null,
            icon: const Icon(Icons.chevron_right),
          ),
          IconButton(
            tooltip: 'الصفحة التالية',
            onPressed: _currentPage < 604 ? () => _pageController.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut) : null,
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(tooltip: appText(context, 'تصغير الخط', 'Decrease font size'), onPressed: () => setState(() => _fontSize = (_fontSize - 2).clamp(18, 42).toDouble()), icon: const Icon(Icons.text_decrease)),
          IconButton(tooltip: appText(context, 'تكبير الخط', 'Increase font size'), onPressed: () => setState(() => _fontSize = (_fontSize + 2).clamp(18, 42).toDouble()), icon: const Icon(Icons.text_increase)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                const Text('رقم الصفحة'),
                const SizedBox(width: 12),
                Expanded(
                  child: Slider(
                    value: _currentPage.toDouble(),
                    min: 1,
                    max: 604,
                    divisions: 603,
                    label: '$_currentPage',
                    onChanged: (value) => _pageController.jumpToPage(value.round() - 1),
                  ),
                ),
                SizedBox(width: 42, child: Text('$_currentPage / 604', textAlign: TextAlign.center)),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              reverse: true,
              itemCount: 604,
              onPageChanged: (index) async {
                final page = index + 1;
                setState(() => _currentPage = page);
                final ayahs = await repository.getPageAyahs(page);
                if (ayahs.isNotEmpty) {
                  await repository.saveReadingPosition(verseKey: ayahs.first.verseKey, pageNumber: page);
                }
              },
              itemBuilder: (context, index) {
                final pageNumber = index + 1;
                return FutureBuilder(
                  future: repository.getPageAyahs(pageNumber),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return const Center(child: Text('تعذر تحميل صفحة المصحف من التخزين المحلي.'));
                    }
                    final ayahs = snapshot.data ?? [];
                    if (ayahs.isEmpty) {
                      return const Center(child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('صفحات المصحف غير متاحة قبل اعتماد النص والبيانات الوصفية.'),
                      ));
                    }
                    final first = ayahs.first;
                    final last = ayahs.last;
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              child: Row(
                                children: [
                                  Expanded(child: Text('سورة ${first.chapterNumber}', style: Theme.of(context).textTheme.labelMedium)),
                                  Text('الجزء ${first.juzNumber ?? '—'}', style: Theme.of(context).textTheme.labelMedium),
                                  Expanded(child: Text('سورة ${last.chapterNumber}', textAlign: TextAlign.end, style: Theme.of(context).textTheme.labelMedium)),
                                ],
                              ),
                            ),
                            Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
                            Expanded(
                              child: ListView(
                                padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                                children: [
                                  for (final ayah in ayahs)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Text(
                                            ayah.textUthmani,
                                            textAlign: TextAlign.justify,
                                            textDirection: TextDirection.rtl,
                                            style: TextStyle(fontSize: _fontSize, height: 2.0),
                                          ),
                                          Row(
                                            children: [
                                              Text('${ayah.chapterNumber}:${ayah.ayahNumber}', style: Theme.of(context).textTheme.labelSmall),
                                              const Spacer(),
                                              IconButton(
                                                tooltip: 'حفظ موضع القراءة',
                                                visualDensity: VisualDensity.compact,
                                                onPressed: () async {
                                                  await repository.saveReadingPosition(verseKey: ayah.verseKey, pageNumber: pageNumber);
                                                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ موضع القراءة')));
                                                },
                                                icon: const Icon(Icons.bookmark_add_outlined),
                                              ),
                                              IconButton(
                                                tooltip: 'إضافة علامة مرجعية',
                                                visualDensity: VisualDensity.compact,
                                                onPressed: () async {
                                                  await repository.addBookmark(surahNumber: ayah.chapterNumber, ayahNumber: ayah.ayahNumber);
                                                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ العلامة المرجعية')));
                                                },
                                                icon: const Icon(Icons.push_pin_outlined),
                                              ),
                                              IconButton(
                                                tooltip: 'التفسير',
                                                visualDensity: VisualDensity.compact,
                                                onPressed: () => _showTafsir(context, repository, ayah.verseKey, ayah.chapterNumber),
                                                icon: const Icon(Icons.menu_book_outlined),
                                              ),
                                            ],
                                          ),
                                          if (ayah != ayahs.last) Divider(color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.45)),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              child: Text('$_currentPage', style: Theme.of(context).textTheme.labelMedium),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}


class _Hafs20PreviewScreen extends StatefulWidget {
  const _Hafs20PreviewScreen();

  @override
  State<_Hafs20PreviewScreen> createState() => _Hafs20PreviewScreenState();
}

class _Hafs20PreviewScreenState extends State<_Hafs20PreviewScreen> {
  late final Future<Hafs20CsvAudit> _audit = _load();
  int _selectedSurah = 1;
  double _fontSize = 27;

  Future<Hafs20CsvAudit> _load() async {
    final csv = await rootBundle.loadString('assets/data/hafs20/Quran_text.csv');
    return const Hafs20AyahCsvParser().parseAndValidate(csv);
  }

  static const List<int> _ayahCounts = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99,
    128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60,
    34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35,
    38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11,
    11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40,
    46, 42, 29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8,
    8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6
  ];

  String _arabicDigits(int value) {
    const western = '0123456789';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    return value.toString().split('').map((digit) {
      final index = western.indexOf(digit);
      return index < 0 ? digit : arabic[index];
    }).join();
  }

  void _changeSurah(int delta) {
    final next = (_selectedSurah + delta).clamp(1, 114);
    if (next != _selectedSurah) setState(() => _selectedSurah = next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('معاينة حفص 20'),
        actions: [
          IconButton(
            tooltip: 'السورة السابقة',
            onPressed: _selectedSurah > 1 ? () => _changeSurah(-1) : null,
            icon: const Icon(Icons.chevron_right),
          ),
          IconButton(
            tooltip: 'السورة التالية',
            onPressed: _selectedSurah < 114 ? () => _changeSurah(1) : null,
            icon: const Icon(Icons.chevron_left),
          ),
        ],
      ),
      body: FutureBuilder<Hafs20CsvAudit>(
        future: _audit,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('تعذر تحميل حزمة الاختبار: ${snapshot.error}'),
              ),
            );
          }

          final audit = snapshot.data!;
          final ayahs = audit.records
              .where((record) => record.surah == _selectedSurah)
              .toList(growable: false);

          return Column(
            children: [
              Material(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'نسخة مراجعة كاملة — Hafs 20',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'المصدر: حزمة QuranEnc الموثقة باسم Hafs_20.zip، '
                        'وتتضمن نص حفص العثماني v20 والخط المطابق له. '
                        'يجب استخدام النص والخط معًا كما توصي وثائق المصدر.',
                        style: TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'أرقام الآيات ظاهرة داخل علامات مستقلة. ملف النص لا يتضمن أرقام الصفحات أو بيانات الأسطر؛ '
                        'لذلك لن نضيف ترقيم صفحات من طبعة أخرى.',
                        style: TextStyle(fontSize: 12, color: Colors.deepOrange),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'تم التحقق بنيويًا من ${audit.records.length} آية في ${audit.surahCounts.length} سورة. '
                        'عدد المحارف الفريدة: ${audit.uniqueCodePoints}.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<int>(
                        value: _selectedSurah,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'اختيار السورة',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: List.generate(114, (index) {
                          final surah = index + 1;
                          return DropdownMenuItem<int>(
                            value: surah,
                            child: Text('السورة $surah · ${_ayahCounts[index]} آية'),
                          );
                        }),
                        onChanged: (value) {
                          if (value != null) setState(() => _selectedSurah = value);
                        },
                      ),
                      Row(
                        children: [
                          const Text('حجم الخط'),
                          Expanded(
                            child: Slider(
                              value: _fontSize,
                              min: 20,
                              max: 40,
                              divisions: 10,
                              label: _fontSize.round().toString(),
                              onChanged: (value) => setState(() => _fontSize = value),
                            ),
                          ),
                          Text(_fontSize.round().toString()),
                        ],
                      ),
                      const Text(
                        'تنبيه الصفحات: ملف حفص 20 الحالي لا يحتوي أرقام صفحات أو بيانات أسطر. '
                        'لن نعرض ترقيم صفحات تقديريًا أو نخلطه بخريطة إصدار آخر.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  itemCount: ayahs.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          children: [
                            Text(
                              'سورة $_selectedSurah',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text('${ayahs.length} آية · بداية السورة $_selectedSurah:1'),
                            const Divider(height: 24),
                          ],
                        ),
                      );
                    }
                    final record = ayahs[index - 1];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      child: RichText(
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.justify,
                        text: TextSpan(
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontFamily: 'Hafs20',
                            fontSize: _fontSize,
                            height: 2.15,
                          ),
                          children: [
                            TextSpan(text: record.uthmani),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Container(
                                width: 34,
                                height: 34,
                                margin: const EdgeInsets.symmetric(horizontal: 5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(context).colorScheme.primary,
                                    width: 1.4,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _arabicDigits(record.ayah),
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(
                                    fontFamily: 'Hafs20',
                                    fontSize: 13,
                                    height: 1,
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}


class PendingTanzilReviewScreen extends ConsumerStatefulWidget {
  const PendingTanzilReviewScreen({super.key});
  @override
  ConsumerState<PendingTanzilReviewScreen> createState() => _PendingTanzilReviewScreenState();
}

class _PendingTanzilReviewScreenState extends ConsumerState<PendingTanzilReviewScreen> {
  late final PageController _controller = PageController();
  int _page = 1;
  double _fontSize = 25;

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(quranRepositoryProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text('معاينة قيد المراجعة · $_page / 604'),
        actions: [
          IconButton(tooltip: 'تصغير الخط', onPressed: () => setState(() => _fontSize = (_fontSize - 2).clamp(18, 42).toDouble()), icon: const Icon(Icons.text_decrease)),
          IconButton(tooltip: 'تكبير الخط', onPressed: () => setState(() => _fontSize = (_fontSize + 2).clamp(18, 42).toDouble()), icon: const Icon(Icons.text_increase)),
        ],
      ),
      body: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          color: Theme.of(context).colorScheme.tertiaryContainer,
          child: const Text(
            'نسخة قراءة تجريبية من نص تنزيل العثماني · لا تمثل اعتمادًا شرعيًا أو طبعة نهائية. النص محفوظ كما ورد من المصدر.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, height: 1.6),
          ),
        ),
        Row(children: [
          IconButton(onPressed: _page > 1 ? () => _controller.previousPage(duration: const Duration(milliseconds: 180), curve: Curves.easeOut) : null, icon: const Icon(Icons.chevron_right)),
          Expanded(child: Slider(value: _page.toDouble(), min: 1, max: 604, divisions: 603, onChanged: (value) => _controller.jumpToPage(value.round() - 1))),
          IconButton(onPressed: _page < 604 ? () => _controller.nextPage(duration: const Duration(milliseconds: 180), curve: Curves.easeOut) : null, icon: const Icon(Icons.chevron_left)),
        ]),
        Expanded(
          child: PageView.builder(
            controller: _controller,
            reverse: true,
            itemCount: 604,
            onPageChanged: (pageIndex) => setState(() => _page = pageIndex + 1),
            itemBuilder: (context, pageIndex) => FutureBuilder(
              future: repository.getPendingReviewPageAyahs(pageIndex + 1),
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError) return const Center(child: Text('تعذر تحميل الصفحة.'));
                final ayahs = snapshot.data ?? [];
                if (ayahs.isEmpty) return const Center(child: Text('لا توجد بيانات لهذه الصفحة في النسخة قيد المراجعة.'));
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Container(
                    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, border: Border.all(color: Theme.of(context).colorScheme.outlineVariant), borderRadius: BorderRadius.circular(16)),
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        for (final ayah in ayahs)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 13),
                            child: Text(ayah.textUthmani, textDirection: TextDirection.rtl, textAlign: TextAlign.justify, style: TextStyle(fontSize: _fontSize, height: 2.05)),
                          ),
                        const Divider(),
                        Center(child: Text('صفحة \${pageIndex + 1} · \${ayahs.first.chapterNumber}:\${ayahs.first.ayahNumber}')),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ]),
    );
  }
}
