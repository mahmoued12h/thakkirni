import 'dart:convert';
import 'dart:io';

import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:thakkirni/features/prayers/engine/prayer_engine.dart';
import 'package:thakkirni/features/prayers/engine/prayer_method.dart';

/// Two independent references:
///  1. api.aladhan.com timings (another implementation, same published method
///     angles), fetched for 29 cities x 5 dates, local HH:MM.
///  2. An astronomical solver written for this test (NOAA/Meeus solar position,
///     iterated at the event time): solar noon, sunrise/sunset at -0.833 deg and Asr.
/// Fixture: test/fixtures/prayer_reference.json (generated 2026-12-01).
void main() {
  tzdata.initializeTimeZones();
  final rows = (jsonDecode(File('test/fixtures/aladhan_reference.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();

  double utcMin(DateTime t) {
    final u = t.toUtc();
    return u.hour * 60 + u.minute + u.second / 60;
  }

  double wrap(double d) {
    while (d > 720) {
      d -= 1440;
    }
    while (d < -720) {
      d += 1440;
    }
    return d;
  }

  final lines = <String>[];
  final worstAladhan = <String, double>{};
  final worstTruth = <String, double>{};

  for (final r in rows) {
    final method = PrayerMethod.byName(r['method'] as String)!;
    final school = (r['school'] as int) == 1 ? Madhab.hanafi : Madhab.shafi;
    final label = '${r['city']} ${r['y']}-${r['m']}-${r['d']} ${school == Madhab.hanafi ? 'hanafi' : 'shafii'}';
    final lat = (r['lat'] as num).toDouble();
    final day = calculateDay(
      latitude: lat,
      longitude: (r['lon'] as num).toDouble(),
      timezoneName: r['tz'] as String,
      year: r['y'] as int,
      month: r['m'] as int,
      day: r['d'] as int,
      settings: PrayerSettings(method: method, madhab: school),
    );
    final ours = {'Fajr': day.fajr, 'Sunrise': day.sunrise, 'Dhuhr': day.dhuhr, 'Asr': day.asr, 'Maghrib': day.maghrib, 'Isha': day.isha};
    final highLat = lat.abs() > 48;

    // 1) cross-check with aladhan. Casablanca is skipped: aladhan applies a
    // different UTC offset for Morocco in winter (our offset comes from the tz database).
    // Asr is checked against the solver (aladhan's Asr uses a different approximation).
    if (r['city'] != 'Casablanca') {
      (r['t'] as Map<String, dynamic>).forEach((k, v) {
        if (k == 'Asr') return;
        if (method == PrayerMethod.dubai && k == 'Sunrise') return; // Dubai's published -3 min offset
        final p = (v as String).split(':');
        final o = ours[k]!;
        final diff = wrap((o.hour * 60 + o.minute + o.second / 60) - (int.parse(p[0]) * 60 + int.parse(p[1])));
        final limit = highLat && (k == 'Fajr' || k == 'Isha') ? 6.0 : 2.6;
        final c1 = r['city'] as String;
        if (diff.abs() > (worstAladhan[c1] ?? 0)) worstAladhan[c1] = diff.abs();
        if (diff.abs() > limit) lines.add('ALADHAN $label $k ours=${o.hour}:${o.minute.toString().padLeft(2, '0')} ref=$v diff=${diff.toStringAsFixed(1)}');
      });
    }

    // 2) solver truth. Method adjustments (e.g. Dubai +3) are the published offsets.
    final adj = method.params().methodAdjustments;
    final truth = r['truth'] as Map<String, dynamic>;
    final checks = <String, List<double>>{
      'Dhuhr': [utcMin(day.dhuhr), (truth['noon'] as num).toDouble() + (adj[Prayer.dhuhr] ?? 0)],
      'Sunrise': [utcMin(day.sunrise), (truth['sunrise'] as num).toDouble() + (adj[Prayer.sunrise] ?? 0)],
      'Asr': [utcMin(day.asr), (truth[school == Madhab.hanafi ? 'asr2' : 'asr1'] as num).toDouble() + (adj[Prayer.asr] ?? 0)],
    };
    checks.forEach((k, v) {
      final diff = wrap(v[0] - v[1]);
      final limit = k == 'Asr' && highLat ? 6.0 : 2.0;
      final city = r['city'] as String;
      if (diff.abs() > (worstTruth[city] ?? 0)) worstTruth[city] = diff.abs();
      if (diff.abs() > limit) lines.add('SOLVER $label $k diff=${diff.toStringAsFixed(1)} min');
    });
  }

  test('prayer times agree with both references', () {
    // ignore: avoid_print
    worstAladhan.forEach((k, v) => print('worst vs aladhan  $k: ${v.toStringAsFixed(1)} min'));
    // ignore: avoid_print
    worstTruth.forEach((k, v) => print('worst vs solver    $k: ${v.toStringAsFixed(1)} min'));
    expect(lines, isEmpty, reason: lines.join('\n'));
  });
}
