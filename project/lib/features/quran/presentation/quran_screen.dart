import 'package:flutter/material.dart';
import '../../../core/localization/app_strings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:html/parser.dart' show parseFragment;

import '../../../core/database/app_database.dart';
import '../data/quran_repository.dart';
import '../domain/quran_audio_models.dart';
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
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.verified_user_outlined), SizedBox(width: 8), Text('المصحف الموثق غير مثبت بعد', style: TextStyle(fontWeight: FontWeight.bold))]),
        const SizedBox(height: 8),
        const Text('لن نعرض نصًا قرآنيًا تجريبيًا. جهّز ملف Tanzil Uthmani الكامل، ثم أجرِ المراجعة التحريرية قبل إتاحته للقراءة.'),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _installQuranBundle,
          icon: const Icon(Icons.sync_rounded),
          label: const Text('تثبيت حزمة المصحف من ملفات التطبيق'),
        ),
        const SizedBox(height: 6),
        const Text('المصدر: Tanzil Project · Uthmani v1.1 · CC BY 3.0', style: TextStyle(fontSize: 12)),
        TextButton(
          onPressed: () => _showTanzilAttribution(context),
          child: const Text('عرض شروط المصدر'),
        ),
      ]),
    ),
  );

  Future<void> _installQuranBundle() async {
    try {
      await ref.read(quranRepositoryProvider).installBundledTanzilQuran();
      if (!mounted) return;
      ref.invalidate(quranChaptersProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم استيراد الحزمة. لن يظهر المصحف حتى اعتماد المراجعة التحريرية في بيان المصدر.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ملفات المصحف غير موجودة أو غير صالحة. نفّذ أداة تنزيل Tanzil أولًا ثم أعد بناء التطبيق.')),
      );
    }
  }

  void _showTanzilAttribution(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('مصدر نص المصحف'),
        content: const SingleChildScrollView(child: Text(
          'Tanzil Quran Text (Uthmani, Version 1.1)\n'
          'Copyright (C) 2007-2021 Tanzil Project\n'
          'License: Creative Commons Attribution 3.0\n\n'
          'يسمح بنسخ النص وتوزيعه حرفيًا، ولا يسمح بتغيير النص. يجب ذكر المصدر والإبقاء على إشعار الحقوق ورابط tanzil.net لمتابعة التحديثات.\n\n'
          'https://tanzil.net/docs/Text_License',
        )),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إغلاق'))],
      ),
    );
  }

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
  bool _saved = false;
  bool _didInitialScroll = false;
  final GlobalKey _initialAyahKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final service = ref.read(quranTafsirServiceProvider);
      if (service == null) return;
      try {
        await service.syncSelectedIfDue();
      } catch (_) {
        // Previously synced tafsir remains readable while offline or when the
        // upstream service is temporarily unavailable.
      }
    });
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

  Future<void> _openAudioPanel(BuildContext context, int chapterNumber) async {
    final service = ref.read(quranAudioServiceProvider);
    final offlineFuture = service.getOfflineLocalAudio(chapterNumber);
    final recitersFuture = service.canFetchOnline
        ? service.getReciters()
        : Future<List<QuranReciter>>.value(const []);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: ListView(shrinkWrap: true, children: [
            Text(appText(context, 'تلاوة سورة $chapterNumber', 'Surah $chapterNumber recitation'), style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(appText(context, 'التلاوات المحفوظة على الجهاز', 'Recitations saved on this device'), style: TextStyle(fontWeight: FontWeight.bold)),
            FutureBuilder<List<LocalQuranAudioFile>>(
              future: offlineFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator());
                }
                final cached = snapshot.data ?? const [];
                if (cached.isEmpty) return const ListTile(title: Text('لا توجد ملفات صوتية محلية لهذه السورة بعد.'));
                return Column(children: cached.map((audio) => ListTile(
                  leading: const Icon(Icons.offline_pin_rounded),
                  title: Text(audio.fileName),
                  subtitle: const Text('ملف محلي · متاح دون إنترنت'),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                      tooltip: 'حذف الملف المحلي',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        await service.deleteLocalAudio(audio);
                        if (mounted) {
                          Navigator.pop(sheetContext);
                          await _openAudioPanel(context, chapterNumber);
                        }
                      },
                    ),
                    const Icon(Icons.play_circle_outline_rounded),
                  ]),
                  onTap: () async {
                    try {
                      await service.playLocalAudio(audio.localPath);
                    } catch (_) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تعذر تشغيل الملف المحلي.')),
                      );
                    }
                  },
                )).toList());
              },
            ),
            const Divider(),
            Text(appText(context, 'قراء متاحون للبث عبر الإنترنت', 'Reciters available to stream online'), style: TextStyle(fontWeight: FontWeight.bold)),
            const Text('بيانات القراء والتلاوات: Quran Foundation', style: TextStyle(fontSize: 11)),
            if (!service.canFetchOnline)
              const Padding(padding: EdgeInsets.all(12), child: Text('الاتصال بالخادم غير مهيأ. يمكنك تشغيل التلاوات المحفوظة أعلاه دون إنترنت.'))
            else
              FutureBuilder<List<QuranReciter>>(
                future: recitersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator());
                  }
                  if (snapshot.hasError) return const Text('تعذر تحميل قائمة القراء.');
                  final reciters = snapshot.data ?? const [];
                  if (reciters.isEmpty) return const Text('لا توجد تلاوات متاحة حاليًا.');
                  return Column(children: reciters.map((reciter) => ListTile(
                    leading: const Icon(Icons.headphones_rounded),
                    title: Text(reciter.name),
                    subtitle: Text([reciter.style, reciter.qiraat].whereType<String>().where((v) => v.isNotEmpty).join(' · ')),
                    trailing: const Icon(Icons.play_circle_outline_rounded),
                    onTap: () async {
                      try {
                        final audio = await service.getChapterAudio(reciter: reciter, chapterNumber: chapterNumber);
                        await service.play(audio);
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('بدأت تلاوة سورة $chapterNumber بصوت ${reciter.name}')),
                        );
                      } catch (_) {
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تعذر تشغيل التلاوة.')),
                        );
                      }
                    },
                  )).toList());
                },
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () async {
                try {
                  final path = await service.importLocalAudio(chapterNumber);
                  if (path == null || !mounted) return;
                  Navigator.pop(sheetContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم استيراد ملف التلاوة وأصبح متاحًا دون إنترنت.')),
                  );
                  await _openAudioPanel(context, chapterNumber);
                } catch (_) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تعذر استيراد الملف. استخدم MP3 أو WAV أو M4A أو AAC أو OGG صالحًا.')),
                  );
                }
              },
              icon: const Icon(Icons.file_upload_outlined),
              label: const Text('استيراد ملف تلاوة من الجهاز'),
            ),
            const SizedBox(height: 8),
            const Text('تلاوات Quran Foundation تُبث عبر الإنترنت. للاستماع دون اتصال، استورد ملفًا صوتيًا تملك حق استخدامه.'),
            const SizedBox(height: 8),
            StreamBuilder<PlayerState>(
              stream: service.playerStateStream,
              builder: (context, snapshot) {
                final playing = snapshot.data?.playing ?? false;
                return Row(children: [
                  IconButton(onPressed: service.pause, icon: const Icon(Icons.pause_circle_outline)),
                  IconButton(onPressed: service.resume, icon: const Icon(Icons.play_circle_outline)),
                  IconButton(onPressed: service.stop, icon: const Icon(Icons.stop_circle_outlined)),
                  Text(playing ? 'التلاوة تعمل' : 'التلاوة متوقفة'),
                ]);
              },
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(quranRepositoryProvider);
    ref.watch(quranAudioServiceProvider);
    ref.watch(quranTafsirServiceProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${widget.chapterNumber}'),
        actions: [
          IconButton(tooltip: 'تشغيل التلاوة وتنزيلها', onPressed: () => _openAudioPanel(context, widget.chapterNumber), icon: const Icon(Icons.headphones_rounded)),
          IconButton(tooltip: appText(context, 'تصغير الخط', 'Decrease font size'), onPressed: () => setState(() => _fontSize = (_fontSize - 2).clamp(18, 42).toDouble()), icon: const Icon(Icons.text_decrease)),
          IconButton(tooltip: appText(context, 'تكبير الخط', 'Increase font size'), onPressed: () => setState(() => _fontSize = (_fontSize + 2).clamp(18, 42).toDouble()), icon: const Icon(Icons.text_increase)),
        ],
      ),
      body: FutureBuilder(
        future: repository.getChapterAyahs(widget.chapterNumber),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          final ayahs = snapshot.data ?? [];
          if (!_didInitialScroll && ayahs.isNotEmpty) {
            _didInitialScroll = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final target = _initialAyahKey.currentContext;
              if (target != null) Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 350), alignment: 0.15);
            });
          }
          if (ayahs.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('لا توجد بيانات قرآنية موثقة لهذه السورة على الجهاز.')));
          return ListView(padding: const EdgeInsets.all(20), children: [
            for (final ayah in ayahs)
              Card(
                key: ayah.verseKey == widget.initialVerseKey ? _initialAyahKey : null,
                child: InkWell(
                  onTap: () async {
                    await repository.saveReadingPosition(verseKey: ayah.verseKey, pageNumber: ayah.pageNumber);
                    if (mounted) setState(() => _saved = true);
                  },
                  child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(ayah.textUthmani, textAlign: TextAlign.justify, style: TextStyle(fontSize: _fontSize, height: 2.0)),
                    const SizedBox(height: 8),
                    Row(children: [
                      Text('﴿${ayah.ayahNumber}﴾', style: Theme.of(context).textTheme.labelLarge),
                      const Spacer(),
                      if (ayah.pageNumber != null || ayah.juzNumber != null)
                        Text(
                          [
                            if (ayah.pageNumber != null) 'صفحة ${ayah.pageNumber}',
                            if (ayah.juzNumber != null) 'جزء ${ayah.juzNumber}',
                          ].join(' · '),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      IconButton(tooltip: appText(context, 'حفظ موضع القراءة', 'Save reading position'), onPressed: () async {
                        await repository.saveReadingPosition(verseKey: ayah.verseKey, pageNumber: ayah.pageNumber);
                        if (mounted) setState(() => _saved = true);
                      }, icon: const Icon(Icons.bookmark_add_outlined)),
                      IconButton(tooltip: appText(context, 'إضافة علامة مرجعية', 'Add bookmark'), onPressed: () async {
                        await repository.addBookmark(surahNumber: ayah.chapterNumber, ayahNumber: ayah.ayahNumber);
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ العلامة المرجعية')));
                      }, icon: const Icon(Icons.push_pin_outlined)),
                      IconButton(tooltip: appText(context, 'التفسير', 'Tafsir'), onPressed: () => _showTafsir(context, repository, ayah.verseKey, widget.chapterNumber), icon: const Icon(Icons.menu_book_outlined)),
                    ]),
                  ]),
                  ),
                ),
              ),
            if (_saved) const Padding(padding: EdgeInsets.all(12), child: Text('تم حفظ موضع القراءة')),
          ]);
        },
      ),
    );
  }
}
