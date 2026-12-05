// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import '../../../core/localization/digits.dart';
import '../../sources/presentation/sources_screen.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/native/native_bridge.dart';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_palettes.dart';
import '../domain/kfgqpc_hafs_v2_csv_parser.dart';
import '../domain/mushaf_repository.dart';
import '../domain/line_balancer.dart';
import '../domain/surah_meta.dart';
import 'mushaf_ornaments.dart';
import '../domain/mushaf_user_data.dart';
import '../../audio/ayah_audio.dart';
import '../../tafsir/tafsir_sheet.dart';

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
/// Page colours. "theme" follows the active palette; "sepia" and "night" are
/// reading tints that only change the Mushaf page, not the rest of the app.
class _PageStyle {
  const _PageStyle({
    required this.bg,
    required this.card,
    required this.card2,
    required this.ink,
    required this.accent,
    required this.accent2,
    required this.line,
  });

  final Color bg, card, card2, ink, accent, accent2, line;

  static const sepia = _PageStyle(
    bg: Color(0xFFE9DABB),
    card: Color(0xFFF4E8CF),
    card2: Color(0xFFEADBB8),
    ink: Color(0xFF3F2E20),
    accent: Color(0xFF8A5A2B),
    accent2: Color(0xFFB0763A),
    line: Color(0xFFCDB68A),
  );
  static const night = _PageStyle(
    bg: Color(0xFF0D0A07),
    card: Color(0xFF16110C),
    card2: Color(0xFF211810),
    ink: Color(0xFFE9DEC6),
    accent: Color(0xFFD9B45A),
    accent2: Color(0xFFC98A52),
    line: Color(0xFF3A2D1E),
  );

  static _PageStyle of(BuildContext context, String tint) {
    if (tint == 'sepia') return sepia;
    if (tint == 'night') return night;
    final p = context.pal;
    return _PageStyle(
      bg: p.scaffold,
      card: p.card,
      card2: p.card2,
      ink: p.ink,
      accent: p.accent,
      accent2: p.accent2,
      line: p.line,
    );
  }
}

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
  String _tint = 'theme';
  bool _chrome = true;
  bool _flip = false;
  static const _tintKey = 'mushaf_tint_v1';
  static const _flipKey = 'mushaf_page_flip_v1';

  @override
  void initState() {
    super.initState();
    KeepAwake.acquire();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = await MushafRepository.load();
      final data = await MushafUserData.open();
      final prefs = await SharedPreferences.getInstance();
      _tint = prefs.getString(_tintKey) ?? 'theme';
      _flip = prefs.getBool(_flipKey) ?? false;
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
    KeepAwake.release();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    AyahAudio.instance.stop();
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

  Widget _pageWidget(int index, MushafRepository repo, _PageStyle style) {
    return _MushafPage(
      lines: repo.linesOnPage(index + 1),
      headers: repo.surahHeadersOnPage(index + 1),
      pageNumber: index + 1,
      juz: repo.juzOnPage(index + 1),
      surahName: repo.surahNameOnPage(index + 1),
      fontSize: _fontSize,
      style: style,
      onAyahTap: _showAyahActions,
      onBackgroundTap: () => _setChrome(!_chrome),
      isBookmarked: (a) => _data?.isBookmarked(a.surah, a.ayah) ?? false,
    );
  }

  void _jumpTo(int page) {
    _controller?.jumpToPage(page.clamp(1, 604).toInt() - 1);
  }

  Future<void> _toggleBookmark(KfgqpcAyahRecord ayah) async {
    final data = _data;
    if (data == null) return;
    final added = await data.toggleBookmark(
      MushafBookmark(
        surah: ayah.surah,
        ayah: ayah.ayah,
        page: ayah.page,
        createdAt: DateTime.now(),
      ),
    );
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? appText(context, 'تم حفظ العلامة', 'Bookmark saved')
              : appText(context, 'تم حذف العلامة', 'Bookmark removed'),
        ),
      ),
    );
  }

  Future<void> _setTint(String tint) async {
    setState(() => _tint = tint);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tintKey, tint);
  }

  /// Page-turn motion is off by default: pages change without animation until
  /// the reader asks for it, so the reader stays calm and cheap.
  Future<void> _setFlip(bool on) async {
    setState(() => _flip = on);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_flipKey, on);
  }

  void _setChrome(bool show) {
    setState(() => _chrome = show);
    SystemChrome.setEnabledSystemUIMode(
      show ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky,
    );
  }

  /// Tap on a word: actions for that ayah.
  void _showAyahActions(KfgqpcAyahRecord ayah) {
    final data = _data;
    if (data == null) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    '${ayah.surahNameAr} · ${appText(context, 'آية', 'Ayah')} ${localizeDigits(ayah.ayah.toString(), arabicLocale: true)}',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                AyahAudioSection(surah: ayah.surah, ayah: ayah.ayah),
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: const Text('التفسير'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    showTafsirSheet(
                      context,
                      surah: ayah.surah,
                      ayah: ayah.ayah,
                      surahName: ayah.surahNameAr,
                      onOpenSurah: (m) {
                        final repo = _repo;
                        if (repo == null || !mounted) return;
                        final list = [
                          for (final r in repo.records)
                            if (r.surah == ayah.surah)
                              (
                                r.ayah,
                                r.uthmani.replaceFirst(_endMarker, '').trim(),
                              ),
                        ];
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SurahTafsirScreen(
                              surah: ayah.surah,
                              surahName: ayah.surahNameAr,
                              mufassir: m,
                              ayat: list,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                ListTile(
                  leading: Icon(
                    data.isBookmarked(ayah.surah, ayah.ayah)
                        ? Icons.bookmark_remove_outlined
                        : Icons.bookmark_add_outlined,
                  ),
                  title: Text(
                    data.isBookmarked(ayah.surah, ayah.ayah)
                        ? appText(context, 'حذف العلامة', 'Remove bookmark')
                        : appText(
                            context,
                            'حفظ علامة هنا',
                            'Bookmark this ayah',
                          ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _toggleBookmark(ayah);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.play_circle_outline),
                  title: Text(
                    appText(
                      context,
                      'متابعة القراءة من هنا',
                      'Resume reading from here',
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    await data.saveLastPage(ayah.page);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          appText(
                            context,
                            'سنفتح المصحف من هذه الصفحة المرة القادمة',
                            'The Mushaf will open at this page next time',
                          ),
                        ),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: Text(appText(context, 'نسخ الآية', 'Copy ayah')),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final text = ayah.uthmani
                        .replaceFirst(_endMarker, '')
                        .trim();
                    await Clipboard.setData(
                      ClipboardData(
                        text:
                            '$text ﴿${localizeDigits(ayah.ayah.toString(), arabicLocale: true)}﴾\n${ayah.surahNameAr}',
                      ),
                    );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(appText(context, 'تم النسخ', 'Copied')),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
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
                    trailing: Icon(
                      data.isBookmarked(ayah.surah, ayah.ayah)
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                    ),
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
                TabBar(
                  tabs: [
                    Tab(text: appText(context, 'السور', 'Surahs')),
                    Tab(text: appText(context, 'الأجزاء', 'Juz')),
                    Tab(text: appText(context, 'العلامات', 'Bookmarks')),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      ListView(
                        children: [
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
                        ],
                      ),
                      ListView(
                        children: [
                          for (final j in repo.juzNumbers)
                            ListTile(
                              title: Text(
                                appText(context, 'الجزء $j', 'Juz $j'),
                              ),
                              trailing: Text('${repo.firstPageOfJuz(j)}'),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _jumpTo(repo.firstPageOfJuz(j));
                              },
                            ),
                        ],
                      ),
                      _BookmarkList(
                        bookmarks: data.bookmarks,
                        surahName: repo.surahName,
                        onOpen: (page) {
                          Navigator.pop(sheetContext);
                          _jumpTo(page);
                        },
                      ),
                    ],
                  ),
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
            child: Text(
              appText(
                context,
                'تعذر فتح بيانات المصحف. لم تنجح فحوصات سلامة الملف، فلن يُعرض أي نص.',
                'The Mushaf data could not be opened. It failed its integrity checks, so no text is shown.',
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    if (repo == null || controller == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final style = _PageStyle.of(context, _tint);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: style.bg,
        appBar: !_chrome
            ? null
            : AppBar(
                title: Text(
                  '${repo.surahNameOnPage(_page)}  ·  '
                  '${appText(context, 'صفحة', 'Page')} $_page',
                ),
                actions: [
                  PopupMenuButton<String>(
                    tooltip: appText(context, 'لون الصفحة', 'Page tint'),
                    icon: const Icon(Icons.palette_outlined),
                    onSelected: (v) {
                      if (v == 'flip') {
                        _setFlip(!_flip);
                      } else {
                        _setTint(v);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'theme',
                        child: Text(appText(context, 'حسب الثيم', 'Theme')),
                      ),
                      PopupMenuItem(
                        value: 'sepia',
                        child: Text(
                          appText(context, 'ورقي (سيبيا)', 'Sepia paper'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'night',
                        child: Text(appText(context, 'ليلي داكن', 'Night')),
                      ),
                      const PopupMenuDivider(),
                      CheckedPopupMenuItem(
                        value: 'flip',
                        checked: _flip,
                        child: Text(
                          appText(
                            context,
                            'حركة تقليب الصفحات',
                            'Page-turn motion',
                          ),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    tooltip: appText(
                      context,
                      'قراءة بملء الشاشة',
                      'Fullscreen',
                    ),
                    icon: const Icon(Icons.fullscreen_rounded),
                    onPressed: () => _setChrome(false),
                  ),
                  IconButton(
                    tooltip: appText(
                      context,
                      'علامات هذه الصفحة',
                      'Bookmark ayat',
                    ),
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
        body: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: PageView.builder(
                    controller: controller,
                    itemCount: MushafRepository.pageCount,
                    onPageChanged: _onPageChanged,
                    itemBuilder: (context, index) => _flip
                        ? AnimatedBuilder(
                            animation: controller,
                            builder: (context, child) {
                              final c = controller;
                              var delta = 0.0;
                              if (c.hasClients && c.position.haveDimensions) {
                                delta =
                                    index - (c.page ?? _page.toDouble());
                              }
                              delta = delta.clamp(-1.0, 1.0);
                              if (delta.abs() < 0.001) return child!;
                              return Transform(
                                alignment: delta > 0
                                    ? Alignment.centerLeft
                                    : Alignment.centerRight,
                                transform: Matrix4.identity()
                                  ..setEntry(3, 2, 0.0012)
                                  ..rotateY(delta * 0.9),
                                child: Opacity(
                                  opacity:
                                      (1 - delta.abs() * 0.35).clamp(0.0, 1.0),
                                  child: child,
                                ),
                              );
                            },
                            child: _pageWidget(index, repo, style),
                          )
                        : _pageWidget(index, repo, style),
                  ),
                ),
                if (_chrome)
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
                if (_chrome)
                  Container(
                    width: double.infinity,
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          appText(
                            context,
                            'نسخة مؤقتة · قيد المراجعة',
                            'Provisional copy · pending review',
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SourcesInfoButton(size: 16),
                      ],
                    ),
                  ),
              ],
            ),
            if (!_chrome)
              Positioned(
                top: 6,
                left: 6,
                child: SafeArea(
                  child: IconButton.filledTonal(
                    tooltip: appText(context, 'إظهار الأدوات', 'Show controls'),
                    icon: const Icon(Icons.fullscreen_exit_rounded),
                    onPressed: () => _setChrome(true),
                  ),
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
    required this.pageNumber,
    required this.juz,
    required this.surahName,
    required this.style,
    required this.onAyahTap,
    required this.onBackgroundTap,
  });

  final int? juz;
  final String surahName;

  final _PageStyle style;
  final void Function(KfgqpcAyahRecord) onAyahTap;
  final VoidCallback onBackgroundTap;

  final int pageNumber;
  final List<MushafPageLine> lines;
  final List<MushafSurahHeader> headers;
  final double fontSize;
  final bool Function(KfgqpcAyahRecord) isBookmarked;

  @override
  Widget build(BuildContext context) {
    final color = style.ink;
    final headerByLine = {for (final h in headers) h.lineNumber: h};
    // The printed edition puts the basmalah on the line under the banner,
    // except for Al-Fatihah (ayah 1) and At-Tawbah (none).
    final basmalahLines = {
      for (final h in headers)
        if (h.surah != 1 && h.surah != 9) h.lineNumber + 1,
    };
    final pal = style;
    final balanced = _balancedPage(pageNumber, lines, isBookmarked);
    final stripText =
        '${juz == null ? '' : 'الجزء ${localizeDigits(juz.toString(), arabicLocale: true)}   '}$surahName'
            .trim();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onBackgroundTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
        decoration: BoxDecoration(
          color: pal.card,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    top: 14,
                    // No ornament and no background on the Mushaf page: plain
                    // paper with the text only. The frame was removed at the
                    // owner's request (option D was rejected too).
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(21, 17, 21, 12),
                      child: LayoutBuilder(
                        builder: (context, box) {
                            // One font size for the whole page, like the printed
                            // Madinah Mushaf. Banner rows are 1.55x a text row.
                            final headerCount = headerByLine.length;
                            final unit =
                                box.maxHeight / (15 + 0.55 * headerCount);
                            final pageFont = _uniformFontSize(
                              balanced.rows,
                              fontSize * 1.6,
                              box.maxWidth,
                              unit,
                            );
                            return Column(
                              children: [
                                for (final line in lines)
                                  Expanded(
                                    flex:
                                        headerByLine.containsKey(
                                          line.lineNumber,
                                        )
                                        ? 155
                                        : 100,
                                    child:
                                        headerByLine.containsKey(
                                          line.lineNumber,
                                        )
                                        ? _bannerFor(
                                            headerByLine[line.lineNumber]!,
                                            pal,
                                          )
                                        : basmalahLines.contains(
                                            line.lineNumber,
                                          )
                                        ? Center(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                _basmalah,
                                                style: TextStyle(
                                                  fontFamily: MushafReaderScreen
                                                      .fontFamily,
                                                  fontSize: pageFont,
                                                  height: 1.0,
                                                  color: color,
                                                ),
                                              ),
                                            ),
                                          )
                                        : balanced
                                              .rows[line.lineNumber - 1]
                                              .isEmpty
                                        ? const SizedBox.expand()
                                        : _TextLine(
                                            units: balanced
                                                .rows[line.lineNumber - 1],
                                            centered: balanced.centered
                                                .contains(line.lineNumber),
                                            fontSize: pageFont,
                                            color: color,
                                            style: style,
                                            onAyahTap: onAyahTap,
                                            isBookmarked: isBookmarked,
                                          ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: PageTopStrip(
                        text: stripText,
                        fontFamily: MushafReaderScreen.fontFamily,
                        color: pal.accent,
                        bg: pal.card,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            PageNumberPill(
              text: localizeDigits(pageNumber.toString(), arabicLocale: true),
              color: pal.accent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bannerFor(MushafSurahHeader h, _PageStyle pal) {
    final meta = kSurahMeta[h.surah - 1];
    final after = surahRevealedBefore(h.surah);
    final nl = (int n) => localizeDigits(n.toString(), arabicLocale: true);
    return SurahBanner(
      title:
          '${nl(h.surah)}  سُورَةُ ${meta.name}  ${meta.meccan ? 'مكية' : 'مدنية'}',
      subtitle:
          'وآياتها ${nl(meta.ayas)}${after == null ? '' : '  نزلت بعد سورة $after'}',
      fontFamily: MushafReaderScreen.fontFamily,
      color: pal.accent,
      lineColor: pal.line,
      bg: pal.card,
    );
  }
}

const String _basmalah = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

/// One printed text line: every word of every segment on the line, spread
/// across the full width. Bookmarked ayat keep a soft highlight.
class _TextLine extends StatelessWidget {
  const _TextLine({
    required this.units,
    required this.centered,
    required this.fontSize,
    required this.color,
    required this.isBookmarked,
    required this.style,
    required this.onAyahTap,
  });

  final _PageStyle style;
  final void Function(KfgqpcAyahRecord) onAyahTap;
  final List<_Unit> units;
  final bool centered;
  final double fontSize;
  final Color color;
  final bool Function(KfgqpcAyahRecord) isBookmarked;

  @override
  Widget build(BuildContext context) {
    final highlight = style.accent.withAlpha(48);
    if (units.isEmpty) return const SizedBox.expand();
    final playingHighlight = style.accent.withAlpha(110);
    return ValueListenableBuilder<int?>(
      valueListenable: AyahAudio.instance.playingKey,
      builder: (context, playing, _) => LayoutBuilder(
        builder: (context, constraints) {
          final natural = _naturalWidth(units, fontSize);
          final scale = natural > constraints.maxWidth && natural > 0
              ? constraints.maxWidth / natural
              : 1.0;
          final effective = fontSize * scale;
          final words = <Widget>[
            for (final unit in units)
              if (unit.word == null)
                AyahRosette(
                  number: _arabicIndic(unit.number),
                  size: effective * 1.2,
                  color: style.accent,
                  bg: style.card,
                )
              else
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onAyahTap(unit.record),
                  child: Text(
                    unit.word!,
                    style: TextStyle(
                      fontFamily: MushafReaderScreen.fontFamily,
                      fontSize: effective,
                      height: 1.0,
                      color: color,
                      backgroundColor:
                          playing != null &&
                              playing ==
                                  AyahAudio.keyOf(
                                    unit.record.surah,
                                    unit.record.ayah,
                                  )
                          ? playingHighlight
                          : (unit.marked ? highlight : null),
                    ),
                  ),
                ),
          ];
          if (words.length == 1) return Center(child: words.first);
          if (centered && natural < constraints.maxWidth * 0.85) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              textDirection: TextDirection.rtl,
              children: [
                for (final w in words)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: effective * 0.06),
                    child: w,
                  ),
              ],
            );
          }
          return SizedBox(
            width: constraints.maxWidth,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              textDirection: TextDirection.rtl,
              children: words,
            ),
          );
        },
      ),
    );
  }
}

typedef _Unit = ({
  String? word,
  int number,
  bool marked,
  KfgqpcAyahRecord record,
});

List<_Unit> _unitsOf(
  MushafPageLine line,
  bool Function(KfgqpcAyahRecord) isBookmarked,
) {
  final units = <_Unit>[];
  for (final segment in line.segments) {
    final marked = isBookmarked(segment.record);
    final text = segment.text;
    final endsAyah = _endMarker.hasMatch(text);
    final body = endsAyah ? text.replaceFirst(_endMarker, '') : text;
    for (final word in MushafRepository.splitWords(body)) {
      units.add((
        word: word,
        number: 0,
        marked: marked,
        record: segment.record,
      ));
    }
    if (endsAyah) {
      units.add((
        word: null,
        number: segment.record.ayah,
        marked: marked,
        record: segment.record,
      ));
    }
  }
  return units;
}

double _naturalWidth(List<_Unit> units, double size) {
  var natural = 0.0;
  for (final unit in units) {
    if (unit.word == null) {
      natural += size * 1.25;
      continue;
    }
    final painter = TextPainter(
      text: TextSpan(
        text: unit.word,
        style: TextStyle(
          fontFamily: MushafReaderScreen.fontFamily,
          fontSize: size,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    natural += painter.width;
    painter.dispose();
  }
  return natural;
}

/// Largest size <= [wanted] at which every line of the page fits on one row.
double _uniformFontSize(
  List<List<_Unit>> rows,
  double wanted,
  double maxWidth,
  double rowHeight,
) {
  const ref = 40.0;
  var size = wanted;
  if (rowHeight > 0) size = size < rowHeight * 0.8 ? size : rowHeight * 0.8;
  for (final units in rows) {
    if (units.isEmpty) continue;
    // Reserve a small gap between words (about 0.12 em each).
    final w = _naturalWidth(units, ref) / ref + 0.12 * (units.length - 1);
    if (w <= 0) continue;
    final fit = maxWidth / w;
    if (fit < size) size = fit;
  }
  return size;
}

class _BalancedPage {
  _BalancedPage(this.rows, this.centered);
  final List<List<_Unit>> rows; // index = printed line number - 1
  final Set<int> centered; // printed line numbers
}

/// Break positions only depend on word widths, not on the font size, so they
/// are computed once per page.
final Map<int, List<int>?> _breakCache = {};
final Map<int, Set<int>> _centeredCache = {};

_BalancedPage _balancedPage(
  int page,
  List<MushafPageLine> lines,
  bool Function(KfgqpcAyahRecord) isBookmarked,
) {
  final flat = <_Unit>[];
  final lo = <int>[];
  final hi = <int>[];
  final originalRows = <List<_Unit>>[];
  for (final line in lines) {
    final row = _unitsOf(line, isBookmarked);
    originalRows.add(row);
    for (final u in row) {
      flat.add(u);
      lo.add(u.record.lineStart);
      hi.add(u.record.lineEnd);
    }
  }
  final textLines = <int>[
    for (var l = 1; l <= 15; l++)
      if (lo.indexed.any((e) => e.$2 <= l && l <= hi[e.$1])) l,
  ];
  if (!_breakCache.containsKey(page)) {
    List<int>? ends;
    try {
      const ref = 40.0;
      final widths = <double>[
        for (final u in flat)
          u.word == null ? ref * 1.25 : _naturalWidth([u], ref),
      ];
      final result = balanceLines(
        widths: widths,
        lo: lo,
        hi: hi,
        textLines: textLines,
      );
      if (result != null) {
        ends = result.ends;
        _centeredCache[page] = {for (final k in result.relaxed) textLines[k]};
      }
    } catch (_) {
      ends = null;
    }
    _breakCache[page] = ends;
  }
  final ends = _breakCache[page];
  if (ends == null || ends.length != textLines.length) {
    return _BalancedPage(originalRows, const <int>{});
  }
  final rows = List<List<_Unit>>.generate(15, (_) => <_Unit>[]);
  var start = 0;
  for (var k = 0; k < textLines.length; k++) {
    rows[textLines[k] - 1] = flat.sublist(start, ends[k]);
    start = ends[k];
  }
  return _BalancedPage(rows, _centeredCache[page] ?? const <int>{});
}

final RegExp _endMarker = RegExp('[\\u00A0 ]*[\\uFC00-\\uFDFF]\\s*\$');

String _arabicIndic(int n) {
  return localizeDigits(n.toString(), arabicLocale: true);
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
    return ListView(
      children: [
        for (final b in bookmarks)
          ListTile(
            title: Text('${surahName(b.surah)} - ${b.ayah}'),
            trailing: Text('${b.page}'),
            onTap: () => onOpen(b.page),
          ),
      ],
    );
  }
}
