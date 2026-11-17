import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/qibla/data/qibla_bearing.dart';

void main() {
  group('Qibla bearing', () {
    test('calculates the initial bearing from Cairo to the Kaaba', () {
      final bearing = qiblaBearing(latitude: 30.0444, longitude: 31.2357);
      expect(bearing, closeTo(136.14, 0.02));
    });

    test('normalizes bearings into the compass range', () {
      final bearing = qiblaBearing(latitude: 30.0444, longitude: 31.2357);
      expect(bearing, greaterThanOrEqualTo(0));
      expect(bearing, lessThan(360));
    });

    test('uses the shortest signed angular difference across north', () {
      expect(headingDifference(359, 1), closeTo(-2, 1e-9));
      expect(headingDifference(1, 359), closeTo(2, 1e-9));
      expect(headingDifference(180, 0), closeTo(-180, 1e-9));
    });
  });
}
