import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/prayers/data/fasting_reminder_service.dart';
import 'package:thakkirni/features/calendar/domain/hijri_date.dart';

void main() {
  group('FastingReminderService', () {
    test('white-day reminders target estimated Hijri days 13 through 15', () {
      final now = DateTime(2026, 11, 14, 12);
      final reminders = FastingReminderService.upcomingWhiteDayReminders(now, horizonDays: 65);
      expect(reminders, isNotEmpty);
      for (final item in reminders) {
        final hijri = HijriDate.fromGregorian(item.fastingDate);
        expect(hijri.day, inInclusiveRange(13, 15));
        expect(item.hijriDay, hijri.day);
        expect(item.reminderAt, DateTime(item.fastingDate.year, item.fastingDate.month, item.fastingDate.day - 1, 20));
      }
    });

    test('does not return an already elapsed reminder', () {
      final now = DateTime(2026, 11, 14, 21);
      final reminders = FastingReminderService.upcomingWhiteDayReminders(now, horizonDays: 65);
      expect(reminders.every((item) => item.reminderAt.isAfter(now)), isTrue);
    });
  });
}
