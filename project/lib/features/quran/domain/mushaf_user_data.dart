// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A verse-level bookmark. Stored locally only (never sent anywhere).
class MushafBookmark {
  const MushafBookmark({
    required this.surah,
    required this.ayah,
    required this.page,
    required this.createdAt,
    this.note = '',
  });

  final int surah;
  final int ayah;
  final int page;
  final DateTime createdAt;
  final String note;

  String get key => '$surah:$ayah';

  Map<String, Object?> toJson() => {
        'surah': surah,
        'ayah': ayah,
        'page': page,
        'createdAt': createdAt.toIso8601String(),
        'note': note,
      };

  static MushafBookmark? tryFromJson(Object? source) {
    if (source is! Map) return null;
    final surah = source['surah'];
    final ayah = source['ayah'];
    final page = source['page'];
    final created = DateTime.tryParse('${source['createdAt']}');
    if (surah is! int || ayah is! int || page is! int || created == null) {
      return null;
    }
    return MushafBookmark(
      surah: surah,
      ayah: ayah,
      page: page,
      createdAt: created,
      note: source['note'] is String ? source['note'] as String : '',
    );
  }
}

/// Bookmarks, last-read page and font size, kept in SharedPreferences.
class MushafUserData {
  MushafUserData(this._prefs);

  static const _bookmarksKey = 'mushaf_bookmarks_v1';
  static const _lastPageKey = 'mushaf_last_page_v1';
  static const _fontSizeKey = 'mushaf_font_size_v1';

  final SharedPreferences _prefs;

  static Future<MushafUserData> open() async =>
      MushafUserData(await SharedPreferences.getInstance());

  int get lastPage {
    final page = _prefs.getInt(_lastPageKey) ?? 1;
    return page < 1 ? 1 : (page > 604 ? 604 : page);
  }

  Future<void> saveLastPage(int page) =>
      _prefs.setInt(_lastPageKey, page.clamp(1, 604).toInt());

  double get fontSize => (_prefs.getDouble(_fontSizeKey) ?? 26).clamp(18, 44).toDouble();

  Future<void> saveFontSize(double size) => _prefs.setDouble(_fontSizeKey, size);

  List<MushafBookmark> get bookmarks {
    final raw = _prefs.getString(_bookmarksKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final list = decoded
          .map(MushafBookmark.tryFromJson)
          .whereType<MushafBookmark>()
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } catch (_) {
      return const [];
    }
  }

  bool isBookmarked(int surah, int ayah) =>
      bookmarks.any((b) => b.key == '$surah:$ayah');

  /// Adds the bookmark, or removes it when it already exists. Returns true if
  /// the verse is bookmarked afterwards.
  Future<bool> toggleBookmark(MushafBookmark bookmark) async {
    final current = bookmarks.toList();
    final index = current.indexWhere((b) => b.key == bookmark.key);
    final added = index < 0;
    if (added) {
      current.add(bookmark);
    } else {
      current.removeAt(index);
    }
    await _prefs.setString(
      _bookmarksKey,
      jsonEncode(current.map((b) => b.toJson()).toList()),
    );
    return added;
  }
}
