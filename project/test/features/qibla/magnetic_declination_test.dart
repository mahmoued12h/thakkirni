import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/qibla/data/magnetic_declination.dart';
import 'package:thakkirni/features/qibla/data/qibla_bearing.dart';

void main() {
  final date = DateTime(2026, 12, 1);
  // Reference values computed independently with the pygeomag library (WMM2025), 2026.92.
  test('declination matches WMM2025 reference values', () {
    expect(magneticDeclination(latitude: 30.0444, longitude: 31.2357, date: date), closeTo(4.77, 0.1));
    expect(magneticDeclination(latitude: 51.5074, longitude: -0.1278, date: date), closeTo(1.23, 0.1));
    expect(magneticDeclination(latitude: 40.7128, longitude: -74.006, date: date), closeTo(-12.46, 0.1));
    expect(magneticDeclination(latitude: -6.2, longitude: 106.8, date: date), closeTo(0.65, 0.1));
  });

  test('qibla bearing matches published values for several cities', () {
    expect(qiblaBearing(latitude: 51.5074, longitude: -0.1278), closeTo(118.99, 0.05));
    expect(qiblaBearing(latitude: 40.7128, longitude: -74.006), closeTo(58.48, 0.05));
    expect(qiblaBearing(latitude: -6.2, longitude: 106.8), closeTo(295.16, 0.05));
  });

  test('smoothAngle takes the short way across north', () {
    expect(smoothAngle(350, 10, factor: 0.5), closeTo(0, 1e-9));
  });

  test('bearingNameAr names Cairo qibla south-east', () {
    expect(bearingNameAr(136.14), 'جنوب شرق');
    expect(bearingNameAr(359), 'شمال');
  });
}
