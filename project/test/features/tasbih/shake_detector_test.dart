import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/tasbih/domain/shake_detector.dart';

void main() {
  group('ShakeDetector', () {
    final start = DateTime(2026, 11, 13, 12);

    test('ignores readings below the shake threshold', () {
      final detector = ShakeDetector();
      expect(detector.shouldCount(x: 0, y: 0, z: 9.81, at: start), isFalse);
    });

    test('counts a strong shake once', () {
      final detector = ShakeDetector();
      expect(detector.shouldCount(x: 19, y: 0, z: 0, at: start), isTrue);
    });

    test('debounces repeated readings inside 850 milliseconds', () {
      final detector = ShakeDetector();
      expect(detector.shouldCount(x: 19, y: 0, z: 0, at: start), isTrue);
      expect(detector.shouldCount(x: 20, y: 0, z: 0, at: start.add(const Duration(milliseconds: 400))), isFalse);
      expect(detector.shouldCount(x: 20, y: 0, z: 0, at: start.add(const Duration(milliseconds: 850))), isTrue);
    });

    test('does not advance debounce when the reading is below threshold', () {
      final detector = ShakeDetector();
      expect(detector.shouldCount(x: 19, y: 0, z: 0, at: start), isTrue);
      expect(detector.shouldCount(x: 0, y: 0, z: 9.81, at: start.add(const Duration(seconds: 1))), isFalse);
      expect(detector.shouldCount(x: 19, y: 0, z: 0, at: start.add(const Duration(seconds: 1))), isTrue);
    });
  });
}
