// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class PageRange {
  const PageRange(this.first, this.last);
  final int first;
  final int last;
  int get length => last - first + 1;
  @override
  String toString() => '$first-$last';
}

/// A reading plan to finish the Quran (604 pages) in [targetDays] days.
/// Pure logic: the caller passes "today" so it can be tested.
/// If the reader falls behind, the remaining pages are shared evenly over the
/// remaining days, with no judgement and no penalty.
class KhatmaPlan {
  const KhatmaPlan({
    required this.startDate,
    required this.targetDays,
    this.completedPages = 0,
    this.totalPages = 604,
  });

  final DateTime startDate;
  final int targetDays;
  final int completedPages;
  final int totalPages;

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// 0 on the start day. Uses UTC dates so daylight-saving shifts cannot
  /// add or remove a day.
  int daysElapsed(DateTime today) {
    final a = DateTime.utc(startDate.year, startDate.month, startDate.day);
    final b = DateTime.utc(today.year, today.month, today.day);
    final days = b.difference(a).inDays;
    return days < 0 ? 0 : days;
  }

  int get remainingPages => totalPages - completedPages;
  bool get isComplete => remainingPages <= 0;

  /// Days left including today. Never less than 1 while unfinished.
  int daysLeft(DateTime today) {
    final left = targetDays - daysElapsed(today);
    return left < 1 ? 1 : left;
  }

  int pagesForToday(DateTime today) {
    if (isComplete) return 0;
    final left = daysLeft(today);
    final perDay = (remainingPages + left - 1) ~/ left;
    return perDay > remainingPages ? remainingPages : perDay;
  }

  /// The pages to read today, or null when the plan is complete.
  PageRange? todayRange(DateTime today) {
    final count = pagesForToday(today);
    if (count <= 0) return null;
    final first = completedPages + 1;
    return PageRange(first, first + count - 1);
  }

  /// Pages that should be done by the end of the previous day on a steady plan.
  int expectedCompleted(DateTime today) {
    final elapsed = daysElapsed(today);
    if (elapsed >= targetDays) return totalPages;
    return (totalPages * elapsed + targetDays - 1) ~/ targetDays;
  }

  /// Pages behind a steady plan (0 when on track or ahead).
  int pagesBehind(DateTime today) {
    final behind = expectedCompleted(today) - completedPages;
    return behind < 0 ? 0 : behind;
  }

  bool isPastTarget(DateTime today) =>
      !isComplete && daysElapsed(today) >= targetDays;

  /// Splits today's range into [parts] nearly equal ranges (for example five,
  /// one after each prayer). Empty when there is nothing to read.
  List<PageRange> splitToday(DateTime today, int parts) {
    final range = todayRange(today);
    if (range == null || parts < 1) return const [];
    final total = range.length;
    final n = parts > total ? total : parts;
    final result = <PageRange>[];
    var start = range.first;
    for (var i = 0; i < n; i++) {
      final size = total ~/ n + (i < total % n ? 1 : 0);
      result.add(PageRange(start, start + size - 1));
      start += size;
    }
    return result;
  }

  /// Records that everything up to and including [page] is read. Never moves
  /// backwards.
  KhatmaPlan markReadThrough(int page) {
    final clamped = page < 0 ? 0 : (page > totalPages ? totalPages : page);
    if (clamped <= completedPages) return this;
    return KhatmaPlan(
      startDate: startDate,
      targetDays: targetDays,
      completedPages: clamped,
      totalPages: totalPages,
    );
  }

  KhatmaPlan markTodayDone(DateTime today) {
    final range = todayRange(today);
    return range == null ? this : markReadThrough(range.last);
  }

  Map<String, Object?> toJson() => {
        'startDate': dateOnly(startDate).toIso8601String(),
        'targetDays': targetDays,
        'completedPages': completedPages,
        'totalPages': totalPages,
      };

  static KhatmaPlan? tryFromJson(Object? source) {
    if (source is! Map) return null;
    final start = DateTime.tryParse('${source['startDate']}');
    final days = source['targetDays'];
    final done = source['completedPages'];
    final total = source['totalPages'];
    if (start == null || days is! int || done is! int || total is! int ||
        days < 1 || days > 3650 || total < 1 || done < 0 || done > total) {
      return null;
    }
    return KhatmaPlan(
      startDate: dateOnly(start),
      targetDays: days,
      completedPages: done,
      totalPages: total,
    );
  }
}

class KhatmaStore {
  KhatmaStore(this._prefs);
  static const _key = 'khatma_plan_v1';
  final SharedPreferences _prefs;

  static Future<KhatmaStore> open() async =>
      KhatmaStore(await SharedPreferences.getInstance());

  KhatmaPlan? load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    try {
      return KhatmaPlan.tryFromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> save(KhatmaPlan plan) =>
      _prefs.setString(_key, jsonEncode(plan.toJson()));

  Future<void> clear() => _prefs.remove(_key);
}
