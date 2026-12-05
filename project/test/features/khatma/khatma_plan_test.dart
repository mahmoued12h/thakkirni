import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thakkirni/features/khatma/domain/khatma_plan.dart';

void main() {
  final start = DateTime(2026, 12, 1);

  test('30-day plan reads 21 pages on day one (604 / 30 rounded up)', () {
    final plan = KhatmaPlan(startDate: start, targetDays: 30);
    final range = plan.todayRange(start)!;
    expect(range.first, 1);
    expect(range.last, 21);
  });

  test('never more than the remaining pages', () {
    final plan = KhatmaPlan(
        startDate: start, targetDays: 30, completedPages: 600);
    final late = start.add(const Duration(days: 45));
    expect(plan.todayRange(late)!.last, 604);
    expect(plan.pagesForToday(late), 4);
    expect(plan.pagesForToday(start), 1); // spread over the 30 days
  });

  test('plan completes: no range and no pages', () {
    final plan = KhatmaPlan(
        startDate: start, targetDays: 30, completedPages: 604);
    expect(plan.isComplete, isTrue);
    expect(plan.todayRange(start), isNull);
    expect(plan.pagesForToday(start), 0);
  });

  test('behind schedule: remaining pages are shared over remaining days', () {
    // Day 11 (10 days elapsed), only 100 pages read. 504 left over 20 days.
    final today = start.add(const Duration(days: 10));
    final plan = KhatmaPlan(
        startDate: start, targetDays: 30, completedPages: 100);
    expect(plan.daysLeft(today), 20);
    expect(plan.pagesForToday(today), 26); // ceil(504 / 20)
    expect(plan.pagesBehind(today), greaterThan(0));
  });

  test('ahead of schedule is not reported as behind', () {
    final today = start.add(const Duration(days: 2));
    final plan = KhatmaPlan(
        startDate: start, targetDays: 30, completedPages: 200);
    expect(plan.pagesBehind(today), 0);
  });

  test('past the target date: finish the rest today, no negative days', () {
    final today = start.add(const Duration(days: 45));
    final plan = KhatmaPlan(
        startDate: start, targetDays: 30, completedPages: 500);
    expect(plan.isPastTarget(today), isTrue);
    expect(plan.daysLeft(today), 1);
    expect(plan.pagesForToday(today), 104);
  });

  test('split today into five parts covers the range exactly', () {
    final plan = KhatmaPlan(startDate: start, targetDays: 30);
    final parts = plan.splitToday(start, 5);
    expect(parts, hasLength(5));
    expect(parts.first.first, 1);
    expect(parts.last.last, 21);
    expect(parts.fold<int>(0, (sum, r) => sum + r.length), 21);
    for (var i = 1; i < parts.length; i++) {
      expect(parts[i].first, parts[i - 1].last + 1);
    }
  });

  test('markTodayDone moves forward and markReadThrough never goes back', () {
    var plan = KhatmaPlan(startDate: start, targetDays: 30);
    plan = plan.markTodayDone(start);
    expect(plan.completedPages, 21);
    expect(plan.markReadThrough(5).completedPages, 21);
    expect(plan.markReadThrough(9999).completedPages, 604);
  });

  test('json round trip and rejection of bad data', () {
    final plan = KhatmaPlan(
        startDate: start, targetDays: 60, completedPages: 42);
    final back = KhatmaPlan.tryFromJson(plan.toJson())!;
    expect(back.targetDays, 60);
    expect(back.completedPages, 42);
    expect(KhatmaPlan.tryFromJson({'startDate': 'x'}), isNull);
    expect(
        KhatmaPlan.tryFromJson({
          'startDate': '2026-12-01T00:00:00.000',
          'targetDays': 30,
          'completedPages': 700,
          'totalPages': 604,
        }),
        isNull);
  });

  test('store saves and loads a plan', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await KhatmaStore.open();
    expect(store.load(), isNull);
    await store.save(KhatmaPlan(startDate: start, targetDays: 30));
    expect(store.load()!.targetDays, 30);
    await store.clear();
    expect(store.load(), isNull);
  });
}
