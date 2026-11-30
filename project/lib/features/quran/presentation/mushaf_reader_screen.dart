import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../domain/kfgqpc_hafs_v2_csv_parser.dart';
import '../domain/mushaf_repository.dart';
import '../domain/mushaf_user_data.dart';

/// Page-by-page reader over the KFGQPC Hafs v2.0 data (604 pages, in order).
///
/// Pages render in the printed 15-line layout: every ayah starts and ends on
/// the exact line the Complex's data records, and lines the printed edition
/// reserves for ornaments stay empty except for the surah-name header. The
/// dataset does not record the exact break positions INSIDE an ayah that
/// spans several lines, so words are distributed across those lines
/// proportionally to their length; no letter is added, removed or altered,
/// and no basmalah text is added where the data has none.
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
                  lines: repo.linesOnPage(index + 1),
                  headers: repo.surahHeadersOnPage(index + 1),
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

/// One printed page: a fixed column of 15 lines. Text lines are justified
/// across the full width like the printed Mushaf; lines the edition
/// reserves for ornaments show only the surah header, if one falls there.
class _MushafPage extends StatelessWidget {
  const _MushafPage({
    required this.lines,
    required this.headers,
    required this.fontSize,
    required this.isBookmarked,
  });

  final List<MushafPageLine> lines;
  final List<MushafSurahHeader> headers;
  final double fontSize;
  final bool Function(KfgqpcAyahRecord) isBookmarked;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    final headerByLine = {for (final h in headers) h.lineNumber: h};
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(children: [
        for (final line in lines)
          Expanded(
            child: line.isEmpty
                ? _OrnamentLine(header: headerByLine[line.lineNumber])
                : _TextLine(
                    line: line,
                    fontSize: fontSize,
                    color: color,
                    isBookmarked: isBookmarked,
                  ),
          ),
      ]),
    );
  }
}

/// An ornament-only line: the surah name header when one belongs here,
/// otherwise a blank line (basmalah separator or closing ornament), which
/// the printed edition fills with artwork this package does not contain.
class _OrnamentLine extends StatelessWidget {
  const _OrnamentLine({this.header});

  final MushafSurahHeader? header;

  @override
  Widget build(BuildContext context) {
    final header = this.header;
    if (header == null) return const SizedBox.expand();
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.primary),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          header.nameAr,
          style: TextStyle(
            fontFamily: MushafReaderScreen.fontFamily,
            fontSize: 22,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

/// One printed text line: every word of every segment on the line, spread
/// across the full width. Bookmarked ayat keep a soft highlight.
class _TextLine extends StatelessWidget {
  const _TextLine({
    required this.line,
    required this.fontSize,
    required this.color,
    required this.isBookmarked,
  });

  final MushafPageLine line;
  final double fontSize;
  final Color color;
  final bool Function(KfgqpcAyahRecord) isBookmarked;

  @override
  Widget build(BuildContext context) {
    final highlight = Theme.of(context).colorScheme.primary.withAlpha(38);
    final units = <({String word, bool marked})>[];
    for (final segment in line.segments) {
      final marked = isBookmarked(segment.record);
      for (final word in MushafRepository.splitWords(segment.text)) {
        units.add((word: word, marked: marked));
      }
    }
    if (units.isEmpty) return const SizedBox.expand();
    return LayoutBuilder(builder: (context, constraints) {
      // Measure every word at the requested size, then shrink the whole
      // line uniformly if it is wider than the page. This keeps every line
      // on one printed line without ever overflowing.
      var natural = 0.0;
      for (final unit in units) {
        final painter = TextPainter(
          text: TextSpan(
            text: unit.word,
            style: TextStyle(
              fontFamily: MushafReaderScreen.fontFamily,
              fontSize: fontSize,
              height: 1.0,
            ),
          ),
          textDirection: TextDirection.rtl,
        )..layout();
        natural += painter.width;
        painter.dispose();
      }
      final scale = natural > constraints.maxWidth && natural > 0
          ? constraints.maxWidth / natural
          : 1.0;
      final effective = fontSize * scale;
      final words = [
        for (final unit in units)
          Text(
            unit.word,
            style: TextStyle(
              fontFamily: MushafReaderScreen.fontFamily,
              fontSize: effective,
              height: 1.0,
              color: color,
              backgroundColor: unit.marked ? highlight : null,
            ),
          ),
      ];
      if (words.length == 1) return Center(child: words.first);
      return SizedBox(
        width: constraints.maxWidth,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          textDirection: TextDirection.rtl,
          children: words,
        ),
      );
    });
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
