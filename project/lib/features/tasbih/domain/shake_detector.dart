// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:math' as math;

/// Filters accelerometer readings into deliberate shake-count events.
/// Accelerometer values include gravity; the threshold is tuned in m/s².
class ShakeDetector {
  ShakeDetector({
    this.threshold = 18.0,
    this.debounce = const Duration(milliseconds: 850),
  });

  final double threshold;
  final Duration debounce;
  DateTime? _lastCountedAt;

  bool shouldCount({
    required double x,
    required double y,
    required double z,
    required DateTime at,
  }) {
    final magnitude = math.sqrt(x * x + y * y + z * z);
    if (magnitude < threshold) return false;
    final previous = _lastCountedAt;
    if (previous != null && at.difference(previous) < debounce) return false;
    _lastCountedAt = at;
    return true;
  }
}
