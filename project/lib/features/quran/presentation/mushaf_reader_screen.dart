import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../domain/kfgqpc_hafs_v2_csv_parser.dart';
import '../domain/mushaf_repository.dart';
import '../domain/mushaf_user_data.dart';

/// Page-by-page reader over the KFGQPC Hafs v2.0 data (604 pages, in order).
///
/// It shows each page's ayat in the Complex's own Hafs font. This is a text
/// view grouped by the Complex's page numbers: it does NOT reproduce the
/// printed 15-line plate (the line numbers are data only). No Quran text is
/// generated or altered, so no basmalah is added where the data has none.
///
/// PROVISIONAL: the data came from an unofficial mirror and has no scholarly
/// sign-off yet. A banner says so on every page.
class MushafReaderScreen extends StatefulWidget {
  const MushafReaderScreen({super.key, this.initialPage});

  /// Opens this page. When null, resumes from the last page read.
  final int? initialPage;

  static const String fontFamily = 'KfgqpcHafs';

  @override
  State<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends State<MushafReaderScreen> {
  MushafRepository? _repo;
  MushafUserData? _data;
  Object? _error;
  PageController? _controller;
  int _page = 1;
  double _fontSize = 26;
  Timer? _saveTimer;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = await MushafRepository.load();
      final data = await MushafUserData.open();
      if (!mounted) return;
      final start = (widget.initialPage ?? data.lastPage).clamp(1, 604).toInt();
      setState(() {
        _repo = repo;
        _data = data;
        _page = start;
        _fontSize = data.fontSize;
        _controller = PageController(initialPage: start - 1);
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _page = index + 1);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), () {
      _data?.saveLastPage(_page);
    });
  }

  void _jumpTo(int page) {
    _controller?.jumpToPage(page.clamp(1, 604).toInt() - 1);
  }

  Future<void> _toggleBookmark(KfgqpcAyahRecord ayah) async {
    final data = _data;
    if (data == null) return;
    final added = await data.toggleBookmark(MushafBookmark(
      surah: ayah.surah,
      ayah: ayah.ayah,
      page: ayah.page,
      createdAt: DateTime.now(),
    ));
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(added
          ? appText(context, 'تم حفظ العلامة', 'Bookmark saved')
          : appText(context, 'تم حذف العلامة', 'Bookmark removed')),
    ));
  }

  void _showAyatSheet() {
    final repo = _repo;
    final data = _data;
    if (repo == null || data == null) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final ayat = repo.ayatOnPage(_page);
          return Directionality(
            textDirection: TextDirection.rtl,
            child: ListView(
              children: [
                for (final ayah in ayat)
                  ListTile(
                    title: Text('${ayah.surahNameAr} - ${ayah.ayah}'),
                    trailing: Icon(data.isBookmarked(ayah.surah, ayah.ayah)
                        ? Icons.bookmark
                        : Icons.bookmark_border),
                    onTap: () async {
                      await _toggleBookmark(ayah);
                      setSheetState(() {});
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showIndexSheet() {
    final repo = _repo;
    final data = _data;
    if (repo == null || data == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: DefaultTabController(
          length: 3,
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.7,
            child: Column(
              children: [
                TabBar(tabs: [
                  Tab(text: appText(context, 'السور', 'Surahs')),
                  Tab(text: appText(context, 'الأجزاء', 'Juz')),
                  Tab(text: appText(context, 'العلامات', 'Bookmarks')),
                ]),
                Expanded(
                  child: TabBarView(children: [
                    ListView(children: [
                      for (final s in repo.surahNumbers)
                        ListTile(
                          leading: Text('$s'),
                          title: Text(repo.surahName(s)),
                          trailing: Text('${repo.firstPageOfSurah(s)}'),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _jumpTo(repo.firstPageOfSurah(s));
                          },
                        ),
                    ]),
                    ListView(children: [
                      for (final j in repo.juzNumbers)
                        ListTile(
                          title: Text(appText(context, 'الجزء $j', 'Juz $j')),
                          trailing: Text('${repo.firstPageOfJuz(j)}'),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _jumpTo(repo.firstPageOfJuz(j));
                          },
                        ),
                    ]),
                    _BookmarkList(
                      bookmarks: data.bookmarks,
                      surahName: repo.surahName,
                      onOpen: (page) {
                        Navigator.pop(sheetContext);
                        _jumpTo(page);
                      },
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = _repo;
    final controller = _controller;
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(appText(
              context,
              'تعذر فتح بيانات المصحف. لم تنجح فحوصات سلامة الملف، فلن يُعرض أي نص.',
              'The Mushaf data could not be opened. It failed its integrity checks, so no text is shown.',
            ), textAlign: TextAlign.center),
          ),
        ),
      );
    }
    if (repo == null || controller == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${repo.surahNameOnPage(_page)}  ·  '
              '${appText(context, 'صفحة', 'Page')} $_page'),
          actions: [
            IconButton(
              tooltip: appText(context, 'علامات هذه الصفحة', 'Bookmark ayat'),
              icon: const Icon(Icons.bookmark_add_outlined),
              onPressed: _showAyatSheet,
            ),
            IconButton(
              tooltip: appText(context, 'الفهرس', 'Index'),
              icon: const Icon(Icons.list_alt_rounded),
              onPressed: _showIndexSheet,
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: controller,
                itemCount: MushafRepository.pageCount,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) => _MushafPage(
                  ayat: repo.ayatOnPage(index + 1),
                  fontSize: _fontSize,
                  isBookmarked: (a) => _data?.isBookmarked(a.surah, a.ayah) ?? false,
                ),
              ),
            ),
            Row(
              children: [
                const SizedBox(width: 12),
                const Icon(Icons.text_fields, size: 18),
                Expanded(
                  child: Slider(
                    min: 18,
                    max: 44,
                    value: _fontSize,
                    onChanged: (v) => setState(() => _fontSize = v),
                    onChangeEnd: (v) => _data?.saveFontSize(v),
                  ),
                ),
              ],
            ),
            Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                appText(
                  context,
                  'المصدر: مجمع الملك فهد (نسخة مؤقتة). النص قيد المراجعة الشرعية ولم يُعتمد بعد.',
                  'Source: King Fahd Complex (provisional copy). Text is pending scholarly review and not yet approved.',
                ),
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MushafPage extends StatelessWidget {
  const _MushafPage({
    required this.ayat,
    required this.fontSize,
    required this.isBookmarked,
  });

  final List<KfgqpcAyahRecord> ayat;
  final double fontSize;
  final bool Function(KfgqpcAyahRecord) isBookmarked;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    final children = <Widget>[];
    var spans = <InlineSpan>[];
    void flush() {
      if (spans.isEmpty) return;
      children.add(Text.rich(
        TextSpan(children: spans),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: MushafReaderScreen.fontFamily,
          fontSize: fontSize,
          height: 2.0,
          color: color,
        ),
      ));
      spans = <InlineSpan>[];
    }

    for (final ayah in ayat) {
      if (ayah.ayah == 1) {
        flush();
        children.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: Text(
              ayah.surahNameAr,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ));
      }
      spans.add(TextSpan(
        text: '${ayah.uthmani} ',
        style: isBookmarked(ayah)
            ? TextStyle(
                backgroundColor:
                    Theme.of(context).colorScheme.primary.withAlpha(38))
            : null,
      ));
    }
    flush();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }
}

class _BookmarkList extends StatelessWidget {
  const _BookmarkList({
    required this.bookmarks,
    required this.surahName,
    required this.onOpen,
  });

  final List<MushafBookmark> bookmarks;
  final String Function(int) surahName;
  final void Function(int page) onOpen;

  @override
  Widget build(BuildContext context) {
    if (bookmarks.isEmpty) {
      return Center(
        child: Text(appText(context, 'لا توجد علامات بعد', 'No bookmarks yet')),
      );
    }
    return ListView(children: [
      for (final b in bookmarks)
        ListTile(
          title: Text('${surahName(b.surah)} - ${b.ayah}'),
          trailing: Text('${b.page}'),
          onTap: () => onOpen(b.page),
        ),
    ]);
  }
}
