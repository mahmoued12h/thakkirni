// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:math' as math;

/// Initial great-circle bearing from a coordinate to the Kaaba, normalized to [0, 360).
double qiblaBearing({required double latitude, required double longitude}) {
  const kaabaLat = 21.4225;
  const kaabaLon = 39.8262;
  final phi = _radians(latitude);
  final phiK = _radians(kaabaLat);
  final deltaLambda = _radians(kaabaLon - longitude);
  final y = math.sin(deltaLambda);
  final x = math.cos(phi) * math.tan(phiK) - math.sin(phi) * math.cos(deltaLambda);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

double headingDifference(double heading, double bearing) =>
    ((heading - bearing + 540) % 360) - 180;

double _radians(double degrees) => degrees * math.pi / 180;
