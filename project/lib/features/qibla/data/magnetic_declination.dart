// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:math' as math;

import 'wmm2025_coefficients.dart';

/// Magnetic declination in degrees (positive = magnetic north is east of true
/// north) from the World Magnetic Model 2025, at sea level.
/// Compass sensors report MAGNETIC heading while the Qibla bearing is relative
/// to TRUE north, so trueHeading = magneticHeading + declination.
double magneticDeclination({required double latitude, required double longitude, DateTime? date}) {
  final now = date ?? DateTime.now();
  final year = now.year + (now.month - 1) / 12 + (now.day - 1) / 365.25;
  const a = 6378.137;
  const f = 1 / 298.257223563;
  const e2 = f * (2 - f);
  const refRadius = 6371.2;
  final ph = latitude * math.pi / 180;
  final lam = longitude * math.pi / 180;
  final rc = a / math.sqrt(1 - e2 * math.sin(ph) * math.sin(ph));
  final p = rc * math.cos(ph);
  final z = rc * (1 - e2) * math.sin(ph);
  final r = math.sqrt(p * p + z * z);
  final phc = math.asin(z / r);
  final th = math.pi / 2 - phc;
  final ct = math.cos(th);
  final st = math.max(math.sin(th), 1e-9);
  const nMax = 12;
  final pn = List.generate(nMax + 1, (_) => List<double>.filled(nMax + 1, 0));
  final dp = List.generate(nMax + 1, (_) => List<double>.filled(nMax + 1, 0));
  pn[0][0] = 1;
  for (var n = 1; n <= nMax; n++) {
    for (var m = 0; m <= n; m++) {
      if (n == m) {
        final k = n == 1 ? 1.0 : math.sqrt((2 * n - 1) / (2 * n));
        pn[n][n] = st * pn[n - 1][n - 1] * k;
        dp[n][n] = k * (st * dp[n - 1][n - 1] + ct * pn[n - 1][n - 1]);
      } else {
        final c = math.sqrt(((n + m) * (n - m)).toDouble());
        final p2 = n >= 2 ? pn[n - 2][m] : 0.0;
        final d2 = n >= 2 ? dp[n - 2][m] : 0.0;
        final s = math.sqrt(math.max(((n - 1) * (n - 1) - m * m).toDouble(), 0));
        pn[n][m] = ((2 * n - 1) * ct * pn[n - 1][m] - s * p2) / c;
        dp[n][m] = ((2 * n - 1) * (ct * dp[n - 1][m] - st * pn[n - 1][m]) - s * d2) / c;
      }
    }
  }
  final dt = year - 2025.0;
  var xp = 0.0, yp = 0.0, zp = 0.0;
  for (final row in kWmm2025) {
    final n = row[0].toInt();
    final m = row[1].toInt();
    final g = row[2] + row[4] * dt;
    final h = row[3] + row[5] * dt;
    final k = math.pow(refRadius / r, n + 2).toDouble();
    final cm = math.cos(m * lam);
    final sm = math.sin(m * lam);
    xp += k * (g * cm + h * sm) * dp[n][m];
    yp += k * m * (g * sm - h * cm) * pn[n][m] / st;
    zp += -(n + 1) * k * (g * cm + h * sm) * pn[n][m];
  }
  final psi = phc - ph;
  final x = xp * math.cos(psi) - zp * math.sin(psi);
  return math.atan2(yp, x) * 180 / math.pi;
}

/// Circular low-pass filter so the needle does not jitter. Angles in degrees.
double smoothAngle(double previous, double next, {double factor = 0.25}) {
  final diff = ((next - previous + 540) % 360) - 180;
  return (previous + diff * factor + 360) % 360;
}

/// Eight-point compass name (Arabic) for a true bearing.
String bearingNameAr(double bearing) {
  const names = ['شمال', 'شمال شرق', 'شرق', 'جنوب شرق', 'جنوب', 'جنوب غرب', 'غرب', 'شمال غرب'];
  return names[((bearing + 22.5) % 360 ~/ 45)];
}
