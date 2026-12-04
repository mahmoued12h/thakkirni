// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import '../../sources/presentation/sources_screen.dart';

import 'package:flutter/material.dart';

import '../../search/engine/smart_search.dart';

import 'package:flutter/services.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_palettes.dart';
import '../data/hadith_library_service.dart';

const String kHadithLibraryNotice =
    'نص مفتوح المصدر (fawazahmed0/hadith-api) لم تتم مراجعته علمياً، ولا توجد درجات في هذا المصدر. قيد المراجعة. للاستفادة الشرعية ارجع إلى طبعة موثوقة وأهل العلم.';

class HadithLibraryScreen extends StatefulWidget {
  const HadithLibraryScreen({super.key});
  @override
  State<HadithLibraryScreen> createState() => _HadithLibraryScreenState();
}

class _HadithLibraryScreenState extends State<HadithLibraryScreen> {
  final _service = HadithLibraryService();
  final Map<String, bool> _downloaded = {};
  final Map<String, double> _progress = {};
  final Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    for (final e in kHadithEditions) {
      _downloaded[e.id] = await _service.isDownloaded(e);
    }
    if (mounted) setState(() {});
  }

  Future<void> _download(HadithEdition e) async {
    setState(() {
      _progress[e.id] = 0;
      _errors.remove(e.id);
    });
    try {
      await _service.download(
        e,
        onProgress: (v) {
          if (mounted) setState(() => _progress[e.id] = v);
        },
      );
    } on FormatException {
      _errors[e.id] = appText(
        context,
        'فشل التحقق من الملف (بصمة SHA-256 غير مطابقة). لم يُحفظ شيء.',
        'Checksum mismatch. Nothing was saved.',
      );
    } catch (error) {
      final detail = error.toString().split('\n').first;
      _errors[e.id] = appText(
        context,
        'تعذر التنزيل. تأكد من الاتصال وحاول مرة أخرى.\n($detail)',
        'Download failed. Check your connection and try again.\n($detail)',
      );
    }
    _progress.remove(e.id);
    await _refresh();
  }

  Future<void> _remove(HadithEdition e) async {
    await _service.remove(e);
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Scaffold(
      appBar: AppBar(
        title: Text(appText(context, 'مكتبة الحديث', 'Hadith library')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: pal.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    appText(
                      context,
                      'نص مفتوح المصدر، قيد المراجعة، بلا درجات.',
                      'Open-source text, pending review, no grades.',
                    ),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const SourcesInfoButton(),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final e in kHadithEditions) _editionCard(context, e),
        ],
      ),
    );
  }

  Widget _editionCard(BuildContext context, HadithEdition e) {
    final have = _downloaded[e.id] ?? false;
    final prog = _progress[e.id];
    final mb = (e.sizeBytes / 1048576).toStringAsFixed(1);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appText(context, e.nameAr, e.nameEn),
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              appText(
                context,
                'يُحمَّل مرة واحدة ($mb ميجا) ثم يعمل بدون إنترنت',
                'Downloaded once ($mb MB), then works offline',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (prog != null)
              LinearProgressIndicator(value: prog > 0 ? prog : null)
            else if (have)
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => HadithBrowserScreen(
                            edition: e,
                            service: _service,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.menu_book_rounded),
                      label: Text(appText(context, 'فتح', 'Open')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: appText(
                      context,
                      'حذف من الجهاز',
                      'Remove from device',
                    ),
                    onPressed: () => _remove(e),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              )
            else
              FilledButton.icon(
                onPressed: () => _download(e),
                icon: const Icon(Icons.download_rounded),
                label: Text(
                  appText(context, 'تنزيل والتحقق', 'Download and verify'),
                ),
              ),
            if (_errors[e.id] != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _errors[e.id]!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class HadithBrowserScreen extends StatefulWidget {
  const HadithBrowserScreen({
    super.key,
    required this.edition,
    required this.service,
  });
  final HadithEdition edition;
  final HadithLibraryService service;
  @override
  State<HadithBrowserScreen> createState() => _HadithBrowserScreenState();
}

class _HadithBrowserScreenState extends State<HadithBrowserScreen> {
  LoadedEdition? _data;
  String? _error;
  String _query = '';
  int? _book;
  final _ctl = TextEditingController();
  SmartSearchIndex? _index;
  List<String> _suggestions = const [];
  static const _maxShown = 150;
  static const _page = 15;
  int _limit = _page;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    widget.service
        .load(widget.edition)
        .then((d) {
          if (mounted) setState(() => _data = d);
        })
        .catchError((Object _) {
          if (mounted) setState(() => _error = 'load');
        });
  }

  List<HadithEntry> _filtered() {
    final d = _data!;
    final qNorm = normalizeArabic(_query.trim())
        .replaceAll(RegExp(r'\s+'), ' ');
    final words = qNorm.split(' ').where((w) => w.length > 1).toList();
    bool inBook(HadithEntry h) => _book == null || h.book == _book;
    if (words.isEmpty) {
      _suggestions = const [];
      return [
        for (final h in d.entries)
          if (inBook(h)) h,
      ].take(_maxShown).toList();
    }
    // Ranking, best first: (1) the whole typed phrase appears in the text,
    // (2) every word appears, ordered by the smart index score, (3) the smart
    // index's closest matches (stems, topic words, spelling mistakes), (4) any
    // other every-word match. The index is built once, on first search.
    final index = _index ??= SmartSearchIndex([
      for (var i = 0; i < d.entries.length; i++)
        SearchDoc(id: '$i', text: d.entries[i].text),
    ]);
    final hits = <HadithEntry>[];
    for (final hit in index.search(_query, limit: 300)) {
      final e = d.entries[int.parse(hit.doc.id)];
      if (inBook(e)) hits.add(e);
    }
    bool allWords(HadithEntry h) => words.every(h.normalized.contains);
    final out = <HadithEntry>[];
    final seen = <HadithEntry>{};
    void add(Iterable<HadithEntry> xs) {
      for (final h in xs) {
        if (out.length >= _maxShown) return;
        if (seen.add(h)) out.add(h);
      }
    }

    if (qNorm.length > 2) {
      final phrase = <HadithEntry>[];
      for (final h in d.entries) {
        if (inBook(h) && h.normalized.contains(qNorm)) phrase.add(h);
        if (phrase.length >= 60) break;
      }
      final rank = {for (var i = 0; i < hits.length; i++) hits[i]: i};
      phrase.sort((x, y) => (rank[x] ?? 9999).compareTo(rank[y] ?? 9999));
      add(phrase);
    }
    add(hits.where(allWords));
    add(hits);
    if (out.length < _maxShown) {
      var n = 0;
      for (final h in d.entries) {
        if (inBook(h) && allWords(h)) {
          add([h]);
          if (++n >= 60) break;
        }
      }
    }
    _suggestions = out.length < 8
        ? index.suggestions(_query, max: 4)
        : const [];
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.edition;
    final title = appText(context, e.nameAr, e.nameEn);
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              appText(
                context,
                'تعذر فتح الملف. احذفه من المكتبة وأعد التنزيل.',
                'Could not open the file. Remove it and download again.',
              ),
            ),
          ),
        ),
      );
    }
    if (_data == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final d = _data!;
    final all = _filtered();
    final shown = all.take(_limit).toList();
    final hasMore = all.length > shown.length;
    final books = d.sections.keys.toList()..sort();
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _ctl,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: appText(
                  context,
                  'ابحث في النص (بدون تشكيل)',
                  'Search the text (diacritics ignored)',
                ),
              ),
              onChanged: (v) => setState(() {
                _query = v;
                _limit = _page;
              }),
            ),
          ),
          if (_suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(appText(context, 'هل تقصد:', 'Did you mean:')),
                  for (final sug in _suggestions)
                    ActionChip(
                      label: Text(sug),
                      onPressed: () {
                        _ctl.text = sug;
                        setState(() {
                          _query = sug;
                          _limit = _page;
                        });
                      },
                    ),
                ],
              ),
            ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: ChoiceChip(
                    label: Text(appText(context, 'كل الكتب', 'All books')),
                    selected: _book == null,
                    onSelected: (_) => setState(() {
                      _book = null;
                      _limit = _page;
                    }),
                  ),
                ),
                for (final b in books)
                  if ((d.sections[b] ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: ChoiceChip(
                        label: Text('$b. ${d.sections[b]}'),
                        selected: _book == b,
                        onSelected: (_) => setState(() {
                          _book = b;
                          _limit = _page;
                        }),
                      ),
                    ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                appText(
                  context,
                  'الأقرب لبحثك: ${shown.length} من ${all.length} · قيد المراجعة',
                  'Closest to your search: ${shown.length} of ${all.length} · pending review',
                ),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ),
          if (d.repairedCorrupt > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  appText(
                    context,
                    'أُصلح نص ${d.repairedCorrupt} حديثًا كان المصدر فقد حرفًا أو تشكيلًا فيه، والمقابلة تمت على نسخة ثانية من الرواية نفسها. النص قيد المراجعة.',
                    '${d.repairedCorrupt} hadith repaired where the source had lost a letter or a diacritic; cross-checked against a second copy of the same narration. Pending review.',
                  ),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          if (d.skippedCorrupt > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  appText(
                    context,
                    'تم إخفاء ${d.skippedCorrupt} حديثًا لأن نصها في المصدر تالف، ولن نعرض نصًا مشوهًا.',
                    '${d.skippedCorrupt} hadith hidden because their source text is corrupted; we do not show garbled text.',
                  ),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(appText(context, 'لا نتائج', 'No results')),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: shown.length + (hasMore ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i >= shown.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: OutlinedButton(
                            onPressed: () => setState(() => _limit += _page),
                            child: Text(
                              appText(context, 'عرض المزيد', 'Show more'),
                            ),
                          ),
                        );
                      }
                      final h = shown[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onLongPress: () {
                            Clipboard.setData(
                              ClipboardData(
                                text: '${h.text}\n(${e.nameAr} - ${h.number})',
                              ),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  appText(context, 'تم النسخ', 'Copied'),
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  h.text,
                                  textDirection: TextDirection.rtl,
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(height: 1.9, fontSize: 18),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${appText(context, e.nameAr, e.nameEn)} · ${appText(context, 'رقم', 'No.')} ${h.number} · ${d.sections[h.book] ?? ''}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
