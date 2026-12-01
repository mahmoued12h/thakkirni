import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/prayers/data/egypt_cities.dart';
import 'package:thakkirni/features/prayers/data/location_service.dart';
import 'package:thakkirni/features/qibla/data/qibla_bearing.dart';

void main() {
  test('every listed city is inside Egypt and has a south-east qibla', () {
    for (final c in egyptCities) {
      expect(c.latitude, inInclusiveRange(21.5, 32.0), reason: c.nameAr);
      expect(c.longitude, inInclusiveRange(24.5, 36.0), reason: c.nameAr);
      final b = qiblaBearing(latitude: c.latitude, longitude: c.longitude);
      expect(b, inInclusiveRange(95, 145), reason: c.nameAr);
    }
  });

  test('coordinate label keeps latitude first and left-to-right', () {
    const c = DeviceCoordinates(latitude: 30.0131, longitude: 31.2089);
    expect(c.label, '\u200E30.0131°N, 31.2089°E');
  });
}
