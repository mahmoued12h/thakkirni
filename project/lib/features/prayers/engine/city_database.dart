// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:math' as math;

/// One row of assets/data/world_cities.tsv (GeoNames cities with population
/// above 15,000, CC BY 4.0, https://www.geonames.org).
class City {
  const City({
    required this.name,
    required this.nameAr,
    required this.countryCode,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    required this.population,
    required this.searchKey,
  });

  final String name;
  final String nameAr;
  final String countryCode;
  final double latitude;
  final double longitude;
  final String timezone;
  final int population;
  final String searchKey;

  String displayName(bool arabic) => arabic && nameAr.isNotEmpty ? nameAr : name;
}

String normalizeCityText(String value) {
  var v = value.toLowerCase();
  v = v.replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '');
  v = v
      .replaceAll('\u0623', '\u0627')
      .replaceAll('\u0625', '\u0627')
      .replaceAll('\u0622', '\u0627')
      .replaceAll('\u0649', '\u064A')
      .replaceAll('\u0629', '\u0647');
  const from = 'àáâãäåçèéêëìíîïñòóôõöøùúûüýÿšžłđ';
  const to = 'aaaaaaceeeeiiiinoooooouuuuyyszld';
  final buffer = StringBuffer();
  for (final rune in v.runes) {
    final ch = String.fromCharCode(rune);
    final idx = from.indexOf(ch);
    buffer.write(idx >= 0 ? to[idx] : ch);
  }
  return buffer.toString().replaceAll(RegExp(r"[^\p{L}\p{N} ]", unicode: true), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
}

class CityDatabase {
  CityDatabase(this.cities);

  final List<City> cities;

  /// Parses the tab separated file: name, arabic name, country, lat, lon,
  /// IANA timezone, population (sorted by population, largest first).
  factory CityDatabase.parse(String tsv) {
    final cities = <City>[];
    for (final line in tsv.split('\n')) {
      if (line.isEmpty) continue;
      final f = line.split('\t');
      if (f.length < 7) continue;
      cities.add(City(
        name: f[0],
        nameAr: f[1],
        countryCode: f[2],
        latitude: double.parse(f[3]),
        longitude: double.parse(f[4]),
        timezone: f[5],
        population: int.tryParse(f[6]) ?? 0,
        searchKey: normalizeCityText('${f[0]} ${f[1]}'),
      ));
    }
    return CityDatabase(cities);
  }

  /// Prefix matches on any word rank above substring matches; ties go to the
  /// bigger city. Returns at most [limit] results.
  List<City> search(String query, {int limit = 25}) {
    final q = normalizeCityText(query);
    if (q.isEmpty) return const [];
    final scored = <MapEntry<City, int>>[];
    for (final c in cities) {
      final key = c.searchKey;
      int score;
      if (key == q) {
        score = 3;
      } else if (key.startsWith(q)) {
        score = 2;
      } else if (key.contains(' $q')) {
        score = 2;
      } else if (key.contains(q)) {
        score = 1;
      } else {
        continue;
      }
      scored.add(MapEntry(c, score));
    }
    scored.sort((a, b) {
      final byScore = b.value.compareTo(a.value);
      return byScore != 0 ? byScore : b.key.population.compareTo(a.key.population);
    });
    return [for (final e in scored.take(limit)) e.key];
  }

  /// Nearest listed city (great-circle), used to suggest a country and method
  /// for a GPS fix. Returns null when the database is empty.
  City? nearest(double latitude, double longitude) {
    City? best;
    var bestD = double.infinity;
    for (final c in cities) {
      final d = _haversineKm(latitude, longitude, c.latitude, c.longitude);
      if (d < bestD) {
        bestD = d;
        best = c;
      }
    }
    return best;
  }
}

double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
  const r = 6371.0088;
  double rad(double d) => d * math.pi / 180;
  final dp = rad(lat2 - lat1);
  final dl = rad(lon2 - lon1);
  final a = math.sin(dp / 2) * math.sin(dp / 2) + math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.sin(dl / 2) * math.sin(dl / 2);
  return 2 * r * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}
