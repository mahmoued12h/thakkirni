// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
/// Pure habit-tracking logic: no storage and no Flutter, so it can be tested
/// on its own. Days are local calendar dates written as yyyy-mm-dd.
String habitDayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime habitParseDay(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

/// Consecutive days ending today (or yesterday, if today is not done yet)
/// on which the habit was done.
int habitCurrentStreak(Set<String> doneDays, DateTime today) {
  var day = DateTime(today.year, today.month, today.day);
  if (!doneDays.contains(habitDayKey(day))) {
    day = DateTime(day.year, day.month, day.day - 1);
  }
  var streak = 0;
  while (doneDays.contains(habitDayKey(day))) {
    streak++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return streak;
}

/// Longest run of consecutive done days.
int habitBestStreak(Set<String> doneDays) {
  if (doneDays.isEmpty) return 0;
  final days = doneDays.map(habitParseDay).toList()..sort();
  var best = 1, run = 1;
  for (var i = 1; i < days.length; i++) {
    final expected = DateTime(days[i - 1].year, days[i - 1].month, days[i - 1].day + 1);
    if (days[i] == expected) {
      run++;
      if (run > best) best = run;
    } else if (days[i] != days[i - 1]) {
      run = 1;
    }
  }
  return best;
}

/// Done flags for the last [count] days, oldest first, ending today.
List<bool> habitLastDays(Set<String> doneDays, DateTime today, {int count = 7}) => [
      for (var i = count - 1; i >= 0; i--)
        doneDays.contains(habitDayKey(DateTime(today.year, today.month, today.day - i))),
    ];
