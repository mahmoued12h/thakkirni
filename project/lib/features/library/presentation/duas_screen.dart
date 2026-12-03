// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../quran/domain/surah_meta.dart';
import '../../quran/presentation/quran_providers.dart';

const _kFavKey = 'duas_favourites_v1';
const _kShowEnKey = 'duas_show_translation';

/// Ayahs whose text begins with the call "رَبَّنَا". Built mechanically from
/// the bundled Tanzil text by one rule (first word is ربنا, وربنا or فربنا).
/// It is a text index, not a ruling that these are the only supplications in
/// the Quran, and it is not scholarly reviewed.
const List<String> kRabbanaAyahs = [
  '2:128', '2:129', '3:8', '3:9', '3:53', '3:192', '3:193', '3:194', //
  '14:37', '14:38', '14:41', '23:107', '33:68', '40:8', '44:12', '60:5',
];

class _Dua {
  _Dua(this.key, this.ar, this.src, {this.tr = '', this.en = ''});
  final String key;
  final String ar;
  final String src;
  final String tr;
  final String en;
}

class _Chapter {
  _Chapter(this.title, this.items);
  final String title;
  final List<_Dua> items;
}

Future<List<_Chapter>> _loadHisn() async {
  final raw = jsonDecode(await rootBundle.loadString('assets/library/hisn.json'))
      as Map<String, dynamic>;
  final en = (jsonDecode(await rootBundle.loadString('assets/library/hisn_en.json'))
      as Map<String, dynamic>)['items'] as Map<String, dynamic>;
  return [
    for (final s in raw['sections'] as List<dynamic>)
      _Chapter((s as Map<String, dynamic>)['t'] as String, [
        for (final i in s['items'] as List<dynamic>)
          _Dua(
            'h:${(i as Map<String, dynamic>)['n']}',
            i['ar'] as String,
            i['src'] as String? ?? '',
            tr: (en[i['n']] as Map<String, dynamic>?)?['tr'] as String? ?? '',
            en: (en[i['n']] as Map<String, dynamic>?)?['en'] as String? ?? '',
          ),
      ]),
  ];
}

/// Duas shelf: read, copy, share and favourite. Text only, no audio.
class DuasScreen extends StatefulWidget {
  const DuasScreen({super.key});

  @override
  State<DuasScreen> createState() => _DuasScreenState();
}

class _DuasScreenState extends State<DuasScreen> {
  late final Future<List<_Chapter>> _future = _loadHisn();
  Set<String> _favs = {};

  @override
  void initState() {
    super.initState();
    _loadFavs();
  }

  Future<void> _loadFavs() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => _favs = (p.getStringList(_kFavKey) ?? []).toSet());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('الأدعية')),
      body: FutureBuilder<List<_Chapter>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final chapters = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book_rounded),
                  title: const Text('آيات تبدأ بنداء «رَبَّنَا»'),
                  subtitle: Text('${kRabbanaAyahs.length} آية من المصحف، مفهرسة بالنص فقط'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const _RabbanaScreen(),
                  )),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.star_rounded),
                  title: const Text('المفضلة'),
                  subtitle: Text('${_favs.length} محفوظة'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () async {
                    await Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => _ChapterScreen(
                        title: 'المفضلة',
                        items: [
                          for (final c in chapters)
                            for (final d in c.items)
                              if (_favs.contains(d.key)) d,
                        ],
                      ),
                    ));
                    _loadFavs();
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text('أدعية وأذكار من حصن المسلم', style: theme.textTheme.titleMedium),
              const SizedBox(height: 4),
              for (var i = 0; i < chapters.length; i++)
                Card(
                  child: ListTile(
                    title: Text(chapters[i].title),
                    subtitle: Text('${chapters[i].items.length}'),
                    trailing: const Icon(Icons.chevron_left_rounded),
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => _ChapterScreen(
                          title: chapters[i].title,
                          items: chapters[i].items,
                        ),
                      ));
                      _loadFavs();
                    },
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'المصدر: حصن المسلم لسعيد بن علي بن وهف القحطاني. النقل الحرفي والترجمة من مجموعة OpenDua '
                '(ترخيص CC BY 4.0، https://opendua.org). حالة المراجعة العلمية: قيد المراجعة. '
                'للإبلاغ عن خطأ أو طلب إزالة: appthakkirni@gmail.com',
                style: theme.textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChapterScreen extends StatefulWidget {
  const _ChapterScreen({required this.title, required this.items});
  final String title;
  final List<_Dua> items;

  @override
  State<_ChapterScreen> createState() => _ChapterScreenState();
}

class _ChapterScreenState extends State<_ChapterScreen> {
  Set<String> _favs = {};
  bool _showEn = true;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _favs = (p.getStringList(_kFavKey) ?? []).toSet();
        _showEn = p.getBool(_kShowEnKey) ?? true;
      });
    });
  }

  Future<void> _toggleFav(String key) async {
    final p = await SharedPreferences.getInstance();
    final s = (p.getStringList(_kFavKey) ?? []).toSet();
    if (!s.add(key)) s.remove(key);
    await p.setStringList(_kFavKey, s.toList());
    if (mounted) setState(() => _favs = s);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: [
        IconButton(
          tooltip: 'النطق والترجمة',
          icon: Icon(_showEn ? Icons.translate_rounded : Icons.translate_outlined),
          onPressed: () async {
            final p = await SharedPreferences.getInstance();
            await p.setBool(_kShowEnKey, !_showEn);
            setState(() => _showEn = !_showEn);
          },
        ),
      ]),
      body: widget.items.isEmpty
          ? const Center(child: Text('لا شيء هنا بعد.'))
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final d in widget.items)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(d.ar, textDirection: TextDirection.rtl,
                          style: theme.textTheme.titleLarge?.copyWith(height: 2.0)),
                      if (_showEn && d.tr.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(d.tr, textDirection: TextDirection.ltr,
                            style: theme.textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
                      ],
                      if (_showEn && d.en.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(d.en, textDirection: TextDirection.ltr, style: theme.textTheme.bodyMedium),
                      ],
                      if (d.src.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text('المصدر: ${d.src}', style: theme.textTheme.bodySmall),
                      ],
                      Row(children: [
                        IconButton(
                          tooltip: 'المفضلة',
                          icon: Icon(_favs.contains(d.key) ? Icons.star_rounded : Icons.star_border_rounded),
                          onPressed: () => _toggleFav(d.key),
                        ),
                        IconButton(
                          tooltip: 'نسخ',
                          icon: const Icon(Icons.copy_rounded),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: '${d.ar}\n${d.src}'));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم النسخ')));
                            }
                          },
                        ),
                        IconButton(
                          tooltip: 'مشاركة',
                          icon: const Icon(Icons.share_rounded),
                          onPressed: () => Share.share('${d.ar}\n${d.src}'),
                        ),
                      ]),
                    ]),
                  ),
                ),
            ]),
    );
  }
}

class _RabbanaScreen extends ConsumerWidget {
  const _RabbanaScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final repo = ref.watch(quranRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('آيات تبدأ بنداء «رَبَّنَا»')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(
          'فهرس نصي آلي لآيات يبدأ نصها بـ«رَبَّنَا»، من نص المصحف المضمّن. ليس حصرًا لكل أدعية القرآن '
          'ولم يُراجع علميًا بعد.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        for (final key in kRabbanaAyahs)
          FutureBuilder(
            future: repo.getAyahByVerseKey(key),
            builder: (context, snap) {
              final a = snap.data;
              final parts = key.split(':');
              final name = kSurahMeta[int.parse(parts[0]) - 1].name;
              final cite = '$name: ${parts[1]}';
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(a?.textUthmani ?? '...', textDirection: TextDirection.rtl,
                        style: theme.textTheme.titleLarge?.copyWith(height: 2.0)),
                    const SizedBox(height: 6),
                    Text(cite, style: theme.textTheme.bodySmall),
                    if (a != null)
                      Row(children: [
                        IconButton(
                          tooltip: 'نسخ',
                          icon: const Icon(Icons.copy_rounded),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: '${a.textUthmani}\n($cite)'));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم النسخ')));
                            }
                          },
                        ),
                        IconButton(
                          tooltip: 'مشاركة',
                          icon: const Icon(Icons.share_rounded),
                          onPressed: () => Share.share('${a.textUthmani}\n($cite)'),
                        ),
                      ]),
                  ]),
                ),
              );
            },
          ),
      ]),
    );
  }
}
