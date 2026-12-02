// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
/// Pure weekly-statistics logic: no storage and no Flutter. Weeks run from
/// Saturday to Friday. Days are local dates written as yyyy-mm-dd.
String statsDayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime statsDate(DateTime d) => DateTime(d.year, d.month, d.day);

/// The Saturday that starts the week containing [day].
DateTime weekStart(DateTime day) {
  final d = statsDate(day);
  // DateTime.saturday == 6
  final back = (d.weekday - DateTime.saturday + 7) % 7;
  return DateTime(d.year, d.month, d.day - back);
}

/// What was recorded on one day.
class DayActivity {
  const DayActivity({this.tasbih = 0, this.athkar = 0, this.quranPages = 0, this.qiyamRakaat = 0, this.habits = 0});
  final int tasbih;
  final int athkar;
  final int quranPages;
  final int qiyamRakaat;
  final int habits;

  bool get active => tasbih > 0 || athkar > 0 || quranPages > 0 || qiyamRakaat > 0 || habits > 0;
}

class AreaTotals {
  const AreaTotals({this.tasbih = 0, this.athkar = 0, this.quranPages = 0, this.qiyamDays = 0, this.habitChecks = 0});
  final int tasbih;
  final int athkar;
  final int quranPages;
  final int qiyamDays;
  final int habitChecks;
}

AreaTotals sumAreas(Iterable<DayActivity> days) {
  var t = 0, a = 0, q = 0, qd = 0, h = 0;
  for (final d in days) {
    t += d.tasbih;
    a += d.athkar;
    q += d.quranPages;
    if (d.qiyamRakaat > 0) qd++;
    h += d.habits;
  }
  return AreaTotals(tasbih: t, athkar: a, quranPages: q, qiyamDays: qd, habitChecks: h);
}

class WeeklyStats {
  const WeeklyStats({
    required this.start,
    required this.elapsedDays,
    required this.dayActive,
    required this.thisWeek,
    required this.lastWeekSamePeriod,
    required this.score,
    required this.streak,
    required this.bestStreak,
  });

  /// Saturday that starts this week.
  final DateTime start;

  /// Days of this week up to and including today (1 to 7).
  final int elapsedDays;

  /// Seven flags, Saturday first. Days after today are false.
  final List<bool> dayActive;
  final AreaTotals thisWeek;

  /// Last week, only the same number of days as [elapsedDays], so the two are comparable.
  final AreaTotals lastWeekSamePeriod;

  /// Consistency, 0 to 100: share of the days counted so far that had any activity.
  final int score;
  final int streak;
  final int bestStreak;
}

/// [days] maps yyyy-mm-dd to that day's activity; missing days count as empty.
WeeklyStats computeWeeklyStats(Map<String, DayActivity> days, DateTime now) {
  final today = statsDate(now);
  final start = weekStart(today);
  final elapsed = today.difference(start).inDays + 1;
  DayActivity at(DateTime d) => days[statsDayKey(d)] ?? const DayActivity();
  DateTime plus(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

  final flags = <bool>[];
  final thisWeekDays = <DayActivity>[];
  for (var i = 0; i < 7; i++) {
    final d = plus(start, i);
    if (i < elapsed) {
      final a = at(d);
      thisWeekDays.add(a);
      flags.add(a.active);
    } else {
      flags.add(false);
    }
  }
  final lastStart = plus(start, -7);
  final lastDays = [for (var i = 0; i < elapsed; i++) at(plus(lastStart, i))];

  // Today only counts against the score once something was done, so a day that
  // has not been lived yet never lowers it.
  final todayActive = flags[elapsed - 1];
  final counted = todayActive ? elapsed : elapsed - 1;
  final activeCounted = flags.take(elapsed).where((f) => f).length;
  final score = counted <= 0 ? 0 : ((activeCounted * 100) / counted).round().clamp(0, 100);

  final activeDays = <String>{
    for (final e in days.entries)
      if (e.value.active) e.key,
  };
  return WeeklyStats(
    start: start,
    elapsedDays: elapsed,
    dayActive: flags,
    thisWeek: sumAreas(thisWeekDays),
    lastWeekSamePeriod: sumAreas(lastDays),
    score: score,
    streak: currentStreak(activeDays, today),
    bestStreak: bestStreak(activeDays),
  );
}

int currentStreak(Set<String> activeDays, DateTime today) {
  var day = statsDate(today);
  if (!activeDays.contains(statsDayKey(day))) day = DateTime(day.year, day.month, day.day - 1);
  var n = 0;
  while (activeDays.contains(statsDayKey(day))) {
    n++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return n;
}

int bestStreak(Set<String> activeDays) {
  if (activeDays.isEmpty) return 0;
  final list = activeDays.map((k) {
    final p = k.split('-');
    return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }).toList()
    ..sort();
  var best = 1, run = 1;
  for (var i = 1; i < list.length; i++) {
    final next = DateTime(list[i - 1].year, list[i - 1].month, list[i - 1].day + 1);
    if (list[i] == next) {
      run++;
      if (run > best) best = run;
    } else if (list[i] != list[i - 1]) {
      run = 1;
    }
  }
  return best;
}

/// Plain encouragement wording for a score. Consistency, never a religious grade.
String consistencyLabelAr(int score, int elapsedDays) {
  if (score >= 85) return 'اتساق ممتاز';
  if (score >= 60) return 'اتساق جيد';
  if (score >= 30) return 'في الطريق';
  return 'ابدأ من جديد';
}

String motivationAr(int score, int streak, int elapsedDays, bool anyActivity) {
  if (!anyActivity) return 'لسه الأسبوع في أوله. خطوة صغيرة النهارده تكفي عشان تبدأ.';
  if (streak >= 7) return 'أسبوع كامل متواصل. حافظ على الإيقاع اللي ماشي عليه.';
  if (score >= 85) return 'أسبوعك منتظم جدًا. كمّل بنفس الهدوء.';
  if (streak >= 3) return 'أيام متتالية ${streak}. كل يوم بيقوّي العادة.';
  if (score >= 60) return 'ماشي كويس. زود يوم أو يومين وهتلاقي الفرق.';
  return 'خطوة صغيرة كل يوم تصنع فرقًا. ابدأ بحاجة بسيطة النهارده.';
}
