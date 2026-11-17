import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/home/domain/mood_companion_content.dart';

void main() {
  group('moodCompanionMessage', () {
    test('returns a distinct Arabic prompt for each supported mood', () {
      const moods = ['Calm', 'Grateful', 'Hopeful', 'Tired', 'Worried', 'Sad'];
      final messages = moods
          .map((mood) => moodCompanionMessage(mood, arabic: true))
          .toSet();
      expect(messages, hasLength(moods.length));
      expect(messages.every((message) => message.isNotEmpty), isTrue);
    });

    test('supports English and unknown values safely', () {
      expect(
        moodCompanionMessage('Sad', arabic: false),
        contains('difficult day'),
      );
      expect(
        moodCompanionMessage('unknown', arabic: true),
        contains('أهلًا بك'),
      );
    });
  });
}
