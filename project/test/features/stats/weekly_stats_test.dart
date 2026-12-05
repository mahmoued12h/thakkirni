import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/stats/weekly_stats_logic.dart';

void main() {
  test('week starts on Saturday', () {
    expect(weekStart(DateTime(2026, 12, 2)), DateTime(2026, 11, 28));
    expect(weekStart(DateTime(2026, 12, 5)), DateTime(2026, 12, 5));
    expect(weekStart(DateTime(2026, 12, 4)), DateTime(2026, 11, 28));
  });

  test('score, streak and last-week comparison', () {
    final days = {
      '2026-11-28': const DayActivity(tasbih: 100),
      '2026-11-29': const DayActivity(athkar: 3),
      '2026-12-01': const DayActivity(quranPages: 5),
      '2026-11-21': const DayActivity(tasbih: 50),
    };
    final s = computeWeeklyStats(days, DateTime(2026, 12, 2));
    expect(s.elapsedDays, 5);
    expect(s.score, 75);
    expect(s.streak, 1);
    expect(s.thisWeek.tasbih, 100);
    expect(s.lastWeekSamePeriod.tasbih, 50);
  });
}
