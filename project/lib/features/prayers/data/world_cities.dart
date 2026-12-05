// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/services.dart' show rootBundle;

import '../engine/city_database.dart';

/// Loads the bundled city list once (GeoNames, CC BY 4.0) and the country names.
class WorldCities {
  static Future<CityDatabase>? _db;
  static Future<Map<String, String>>? _countries;

  static Future<CityDatabase> load() =>
      _db ??= rootBundle.loadString('assets/data/world_cities.tsv').then(CityDatabase.parse);

  static Future<Map<String, String>> countries() => _countries ??= rootBundle.loadString('assets/data/world_countries.tsv').then((text) {
        final map = <String, String>{};
        for (final line in text.split('\n')) {
          final f = line.split('\t');
          if (f.length >= 2) map[f[0]] = f[1];
        }
        return map;
      });
}
