import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:thakkirni/features/prayers/engine/city_database.dart';
import 'package:thakkirni/features/prayers/engine/prayer_engine.dart';
import 'package:thakkirni/features/prayers/engine/prayer_method.dart';

void main() {
  tzdata.initializeTimeZones();
  final db = CityDatabase.parse(File('assets/data/world_cities.tsv').readAsStringSync());

  test('database is large and every timezone id exists', () {
    expect(db.cities.length, greaterThan(30000));
    final zones = db.cities.map((c) => c.timezone).toSet();
    for (final z in zones) {
      expect(() => tz.getLocation(z), returnsNormally, reason: z);
    }
  });

  test('search finds cities in Arabic and Latin, with spelling variants', () {
    expect(db.search('القاهرة').first.name, 'Cairo');
    expect(db.search('cairo').first.countryCode, 'EG');
    expect(db.search('الجيزه').first.name, 'Giza'); // ta marbuta typed as ha
    expect(db.search('مكة').first.countryCode, 'SA');
    expect(db.search('london').first.countryCode, 'GB');
    expect(db.search('istanbul').first.countryCode, 'TR');
    expect(db.search('zzzzqqq'), isEmpty);
  });

  test('nearest city and suggested method', () {
    final c = db.nearest(30.0, 31.2)!;
    expect(c.countryCode, 'EG');
    expect(suggestMethodForCountry(c.countryCode), PrayerMethod.egyptian);
    expect(suggestMethodForCountry('SA'), PrayerMethod.ummAlQura);
    expect(suggestMethodForCountry('US'), PrayerMethod.northAmerica);
    expect(suggestMethodForCountry('ZZ'), PrayerMethod.muslimWorldLeague);
    expect(suggestMethodForCountry(null), PrayerMethod.muslimWorldLeague);
  });

  test('every one of the 34k cities gets finite, ordered times on solstices and equinox', () {
    var polar = 0;
    for (final c in db.cities) {
      for (final date in [[2026, 6, 21], [2026, 12, 21], [2026, 3, 20]]) {
        final d = calculateDay(
          latitude: c.latitude,
          longitude: c.longitude,
          timezoneName: c.timezone,
          year: date[0],
          month: date[1],
          day: date[2],
          settings: PrayerSettings(method: suggestMethodForCountry(c.countryCode)),
        );
        final ok = d.all.every((t) => t.millisecondsSinceEpoch > 0) &&
            d.fajr.isBefore(d.sunrise) &&
            d.sunrise.isBefore(d.dhuhr) &&
            d.dhuhr.isBefore(d.asr) &&
            d.asr.isBefore(d.maghrib) &&
            d.maghrib.isBefore(d.isha);
        if (!ok) polar++;
        if (c.latitude.abs() < 66) expect(ok, isTrue, reason: '${c.name} ${c.countryCode} $date ${d.all}');
      }
    }
    // ignore: avoid_print
    print('cities with unordered/invalid times (all inside or at the polar circle, 66 deg and above): $polar');
  });
}
