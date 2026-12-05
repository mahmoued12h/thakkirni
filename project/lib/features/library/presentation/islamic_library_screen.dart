// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../../core/config/build_flavour.dart';

import '../../../core/localization/app_strings.dart';
import 'hadith_library_screen.dart';

/// Strips Arabic diacritics and unifies letter forms so search matches the
/// plain spelling.
String normalizeArabic(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if ((r >= 0x064B && r <= 0x065F) ||
        r == 0x0670 ||
        r == 0x0640 ||
        r == 0x200F ||
        r == 0x200C)
      continue;
    switch (r) {
      case 0x0623:
      case 0x0625:
      case 0x0622:
      case 0x0671:
        b.writeCharCode(0x0627);
      case 0x0649:
        b.writeCharCode(0x064A);
      case 0x0629:
        b.writeCharCode(0x0647);
      default:
        b.writeCharCode(r);
    }
  }
  return b.toString();
}

class LibraryItem {
  LibraryItem(this.n, this.ar, this.src) : norm = normalizeArabic(ar);
  final String n;
  final String ar;
  final String src;
  final String norm;
}

class LibrarySection {
  LibrarySection(this.title, this.items);
  final String title;
  final List<LibraryItem> items;
}

class LibraryBook {
  LibraryBook(this.id, this.name, this.author, this.sections);
  final String id;
  final String name;
  final String author;
  final List<LibrarySection> sections;
}

/// One shelf entry: asset id, shown name, short note.
class _Shelf {
  const _Shelf(this.title, this.books);
  final String title;
  final List<_Entry> books;
}

class _Entry {
  const _Entry(this.id, this.note);
  final String id;
  final String note;
}

const _shelves = <_Shelf>[
  _Shelf('الحديث', [
    _Entry('nawawi40', 'الأربعون النووية'),
    _Entry('qudsi40', 'الأربعون القدسية'),
    _Entry('riyadussalihin', 'رياض الصالحين'),
  ]),
  _Shelf('الجنة والنار', [
    _Entry('takhwif', 'التخويف من النار'),
    _Entry('hadi_arwah', 'حادي الأرواح (مقتطف: ٥ أبواب)'),
  ]),
  _Shelf('الأذكار والأدعية', [
    _Entry('hisn', 'حصن المسلم'),
    _Entry('adhkar_nawawi', 'الأذكار النووية'),
  ]),
];

/// Shelves as this build may show them: entries whose text is not cleared for
/// this flavour are dropped, and a shelf left with nothing disappears.
List<_Shelf> _visibleShelves() {
  final out = <_Shelf>[];
  for (final shelf in _shelves) {
    final books = <_Entry>[
      for (final e in shelf.books)
        if (libraryEntryAvailable(e.id)) e,
    ];
    if (books.isNotEmpty) out.add(_Shelf(shelf.title, books));
  }
  return out;
}

class IslamicLibraryScreen extends StatefulWidget {
  const IslamicLibraryScreen({super.key});

  @override
  State<IslamicLibraryScreen> createState() => _IslamicLibraryScreenState();
}

class _IslamicLibraryScreenState extends State<IslamicLibraryScreen> {
  final Map<String, LibraryBook> _cache = {};
  final _search = TextEditingController();
  List<_Hit> _hits = const [];
  bool _searching = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static Future<LibraryBook> loadBook(
    String id,
    Map<String, LibraryBook> cache,
  ) async {
    final cached = cache[id];
    if (cached != null) return cached;
    final raw = await rootBundle.loadString('assets/library/$id.json');
    final d = jsonDecode(raw) as Map<String, dynamic>;
    final book = LibraryBook(
      id,
      d['name_ar'] as String,
      d['author_ar'] as String,
      [
        for (final s in d['sections'] as List<dynamic>)
          LibrarySection((s as Map<String, dynamic>)['t'] as String, [
            for (final i in s['items'] as List<dynamic>)
              LibraryItem(
                (i as Map<String, dynamic>)['n'].toString(),
                i['ar'] as String,
                (i['src'] ?? '') as String,
              ),
          ]),
      ],
    );
    cache[id] = book;
    return book;
  }

  Future<void> _runSearch(String q) async {
    final query = normalizeArabic(q.trim());
    if (query.length < 2) {
      setState(() => _hits = const []);
      return;
    }
    setState(() => _searching = true);
    final hits = <_Hit>[];
    for (final shelf in _visibleShelves()) {
      for (final e in shelf.books) {
        final book = await loadBook(e.id, _cache);
        for (final s in book.sections) {
          for (final i in s.items) {
            if (i.norm.contains(query)) {
              hits.add(_Hit(book, s, i));
              if (hits.length >= 80) break;
            }
          }
          if (hits.length >= 80) break;
        }
      }
    }
    if (mounted) {
      setState(() {
        _hits = hits;
        _searching = false;
      });
    }
  }

  /// صحيح البخاري وصحيح مسلم: تنزيل عند الطلب، خارج النسخة المخففة.
  Widget _sahihaynShelf(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 6),
          child: Text(
            'الصحيحان (تنزيل عند الطلب)',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.download_rounded),
            title: const Text('صحيح البخاري وصحيح مسلم'),
            subtitle: const Text('يُنزَّلان مرة واحدة ثم يُقرآن دون اتصال'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const HadithLibraryScreen(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final searching = _search.text.trim().length >= 2;
    final shelves = _visibleShelves();
    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'المكتبة', 'Library'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _search,
            onChanged: _runSearch,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: appText(
                context,
                'ابحث في كل الكتب',
                'Search all books',
              ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          if (searching) ...[
            if (_searching) const LinearProgressIndicator(),
            if (!_searching && _hits.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(appText(context, 'لا نتائج.', 'No results.')),
              ),
            for (final h in _hits)
              Card(
                child: ListTile(
                  title: Text(
                    h.item.ar,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text('${h.book.name} · ${h.item.n}'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          _SectionScreen(book: h.book, section: h.section),
                    ),
                  ),
                ),
              ),
          ] else ...[
            for (final shelf in shelves) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 6),
                child: Text(
                  shelf.title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              for (final e in shelf.books)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_rounded),
                    title: Text(e.note),
                    onTap: () async {
                      final book = await loadBook(e.id, _cache);
                      if (!context.mounted) return;
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => _BookScreen(book: book),
                        ),
                      );
                    },
                  ),
                ),
            ],
            if (!kFdroidFlavour) _sahihaynShelf(context),
            const SizedBox(height: 12),
            Text(
              'قريبًا بإذن الله: التفسير والسيرة والكبائر والسنن. تُضاف الكتب فقط بعد التحقق من ترخيصها. النصوص هنا من مجموعة open-hadith-data (CC0) وهي غير مراجعة علميًا بعد.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _Hit {
  _Hit(this.book, this.section, this.item);
  final LibraryBook book;
  final LibrarySection section;
  final LibraryItem item;
}

class _BookScreen extends StatelessWidget {
  const _BookScreen({required this.book});
  final LibraryBook book;

  @override
  Widget build(BuildContext context) {
    final single = book.sections.length == 1;
    if (single) return _SectionScreen(book: book, section: book.sections.first);
    return Scaffold(
      appBar: AppBar(title: Text(book.name)),
      body: ListView.builder(
        itemCount: book.sections.length,
        itemBuilder: (context, i) {
          final s = book.sections[i];
          return ListTile(
            title: Text(s.title),
            subtitle: Text('${s.items.length}'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _SectionScreen(book: book, section: s),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionScreen extends StatelessWidget {
  const _SectionScreen({required this.book, required this.section});
  final LibraryBook book;
  final LibrarySection section;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(section.title, overflow: TextOverflow.ellipsis),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: section.items.length,
        separatorBuilder: (_, __) => const Divider(height: 28),
        itemBuilder: (context, i) {
          final it = section.items[i];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                it.ar,
                style: const TextStyle(fontSize: 19, height: 1.9),
              ),
              const SizedBox(height: 6),
              Text(
                '${book.name} · ${it.n}${it.src.isNotEmpty ? '\n${it.src}' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}
