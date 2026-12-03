// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One mufassir in the picker. Only entries with [assetPath] have text bundled;
/// the others are shown disabled with "قريبًا" until their source is cleared.
class Mufassir {
  const Mufassir(this.id, this.nameAr, {this.assetPath, this.credit});
  final String id;
  final String nameAr;
  final String? assetPath;
  final String? credit;
  bool get available => assetPath != null;
}

const kMufassirs = <Mufassir>[
  Mufassir('tabari', 'الطبري'),
  Mufassir('ibnkathir', 'ابن كثير'),
  Mufassir('qurtubi', 'القرطبي'),
  Mufassir('baghawi', 'البغوي'),
  Mufassir('jalalayn', 'الجلالين'),
  Mufassir('saadi', 'السعدي'),
  Mufassir(
    'muyassar',
    'الميسر',
    assetPath: 'assets/tafsir/muyassar.json',
    credit: 'التفسير الميسر، مجمع الملك فهد لطباعة المصحف الشريف. المصدر: QuranEnc.com (arabic_moyassar). النص كما نُشر دون تعديل.',
  ),
];

const kTafsirKey = 'tafsir_selected';

class TafsirStore {
  static final Map<String, Map<String, dynamic>> _cache = {};

  static Future<String?> ayahText(Mufassir m, int surah, int ayah) async {
    final path = m.assetPath;
    if (path == null) return null;
    final data = _cache[m.id] ??=
        jsonDecode(await rootBundle.loadString(path)) as Map<String, dynamic>;
    final list = data['$surah'] as List<dynamic>?;
    if (list == null || ayah < 1 || ayah > list.length) return null;
    return list[ayah - 1] as String;
  }
}

void showTafsirSheet(
  BuildContext context, {
  required int surah,
  required int ayah,
  required String surahName,
  void Function(Mufassir)? onOpenSurah,
}) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => Directionality(
      textDirection: TextDirection.rtl,
      child: _TafsirBody(
        surah: surah,
        ayah: ayah,
        surahName: surahName,
        onOpenSurah: onOpenSurah,
      ),
    ),
  );
}

class _TafsirBody extends StatefulWidget {
  const _TafsirBody({
    required this.surah,
    required this.ayah,
    required this.surahName,
    this.onOpenSurah,
  });
  final void Function(Mufassir)? onOpenSurah;
  final int surah;
  final int ayah;
  final String surahName;

  @override
  State<_TafsirBody> createState() => _TafsirBodyState();
}

class _TafsirBodyState extends State<_TafsirBody> {
  Mufassir _m = kMufassirs.last;
  String? _text;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(kTafsirKey);
    final saved = kMufassirs.where((m) => m.id == id && m.available);
    _m = saved.isNotEmpty ? saved.first : kMufassirs.last;
    await _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    String? t;
    try {
      t = await TafsirStore.ayahText(_m, widget.surah, widget.ayah);
    } catch (_) {
      t = null;
    }
    if (mounted) {
      setState(() {
        _text = t;
        _loading = false;
      });
    }
  }

  Future<void> _pick(Mufassir m) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kTafsirKey, m.id);
    _m = m;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'تفسير ${widget.surahName} · الآية ${widget.ayah}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final m in kMufassirs)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(
                          m.available ? m.nameAr : '${m.nameAr} · قريبًا',
                        ),
                        selected: m.id == _m.id,
                        onSelected: m.available ? (_) => _pick(m) : null,
                      ),
                    ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(
                            _text ?? 'لا يوجد نص لهذه الآية.',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              height: 1.9,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (widget.onOpenSurah != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                  widget.onOpenSurah!(_m);
                                },
                                icon: const Icon(Icons.menu_book_rounded),
                                label: Text(
                                  'افتح سورة ${widget.surahName} كاملة بتفسير ${_m.nameAr}',
                                ),
                              ),
                            ),
                          if (_m.credit != null)
                            Text(_m.credit!, style: theme.textTheme.bodySmall),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reads a whole surah: each ayah followed by its tafsir from [m].
class SurahTafsirScreen extends StatelessWidget {
  const SurahTafsirScreen({
    super.key,
    required this.surah,
    required this.surahName,
    required this.mufassir,
    required this.ayat,
  });
  final int surah;
  final String surahName;
  final Mufassir mufassir;

  /// (ayah number, ayah text) pairs of the surah.
  final List<(int, String)> ayat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('سورة $surahName · تفسير ${mufassir.nameAr}'),
        ),
        body: FutureBuilder<Map<int, String>>(
          future: () async {
            final out = <int, String>{};
            for (final a in ayat) {
              final t = await TafsirStore.ayahText(mufassir, surah, a.$1);
              if (t != null) out[a.$1] = t;
            }
            return out;
          }(),
          builder: (context, snap) {
            if (!snap.hasData)
              return const Center(child: CircularProgressIndicator());
            final texts = snap.data!;
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: ayat.length + 1,
              separatorBuilder: (_, __) => const Divider(height: 28),
              itemBuilder: (context, i) {
                if (i == ayat.length) {
                  return Text(
                    mufassir.credit ?? '',
                    style: theme.textTheme.bodySmall,
                  );
                }
                final a = ayat[i];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '﴿${a.$2}﴾ [${a.$1}]',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        height: 1.9,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      texts[a.$1] ?? '',
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.9),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
