import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/qibla/data/qibla_bearing.dart';

/// Independent vector method: angle of the Kaaba direction projected on the
/// local tangent plane (no spherical-trigonometry formula shared with the app).
double vectorBearing(double lat, double lon) {
  List<double> v(double la, double lo) {
    final p = la * math.pi / 180, l = lo * math.pi / 180;
    return [math.cos(p) * math.cos(l), math.cos(p) * math.sin(l), math.sin(p)];
  }
  final a = v(lat, lon), k = v(21.4225, 39.8262);
  final p = lat * math.pi / 180, l = lon * math.pi / 180;
  final north = [-math.sin(p) * math.cos(l), -math.sin(p) * math.sin(l), math.cos(p)];
  final east = [-math.sin(l), math.cos(l), 0.0];
  double dot(List<double> x, List<double> y) => x[0] * y[0] + x[1] * y[1] + x[2] * y[2];
  final d = [k[0] - a[0], k[1] - a[1], k[2] - a[2]];
  return (math.atan2(dot(d, east), dot(d, north)) * 180 / math.pi + 360) % 360;
}

double angDiff(double a, double b) => ((a - b + 540) % 360 - 180).abs();

void main() {
  final rows = (jsonDecode(File('test/fixtures/qibla_reference.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
  test('qibla bearing matches aladhan and an independent vector method in 41 cities', () {
    var worstA = 0.0, worstV = 0.0;
    for (final r in rows) {
      if (r['city'] == 'Makkah') continue; // the app's own coordinates for Makkah are the Kaaba itself: direction undefined
      final lat = (r['lat'] as num).toDouble(), lon = (r['lon'] as num).toDouble();
      final ours = qiblaBearing(latitude: lat, longitude: lon);
      final a = angDiff(ours, (r['qibla'] as num).toDouble());
      final v = angDiff(ours, vectorBearing(lat, lon));
      worstA = math.max(worstA, a);
      worstV = math.max(worstV, v);
      expect(a, lessThan(0.1), reason: '${r['city']} ours=$ours aladhan=${r['qibla']}');
      expect(v, lessThan(0.01), reason: '${r['city']} vector');
    }
    // ignore: avoid_print
    print('cities=${rows.length} worst vs aladhan=${worstA.toStringAsFixed(3)} deg, worst vs vector=${worstV.toStringAsFixed(5)} deg');
  });
  test('Kaaba itself and near antipode do not produce NaN', () {
    expect(qiblaBearing(latitude: 21.4225, longitude: 39.8262).isNaN, isFalse);
    expect(qiblaBearing(latitude: -21.4225, longitude: -140.1738).isNaN, isFalse);
  });
}
