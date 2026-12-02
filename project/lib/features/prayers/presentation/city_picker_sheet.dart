// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';

import 'package:flutter/material.dart';

import '../data/world_cities.dart';
import '../engine/city_database.dart';

/// Search any of ~34,000 cities (GeoNames, population above 15,000) by Arabic
/// or English name. Pops with the chosen [City].
Future<City?> showCityPicker(BuildContext context) {
  return showModalBottomSheet<City>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => const _CityPickerBody(),
  );
}

class _CityPickerBody extends StatefulWidget {
  const _CityPickerBody();

  @override
  State<_CityPickerBody> createState() => _CityPickerBodyState();
}

class _CityPickerBodyState extends State<_CityPickerBody> {
  CityDatabase? _db;
  Map<String, String> _countries = const {};
  List<City> _results = const [];
  Object? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    () async {
      try {
        final db = await WorldCities.load();
        final countries = await WorldCities.countries();
        if (!mounted) return;
        setState(() {
          _db = db;
          _countries = countries;
        });
      } catch (error) {
        if (mounted) setState(() => _error = error);
      }
    }();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), () {
      final db = _db;
      if (db == null || !mounted) return;
      setState(() => _results = db.search(value));
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * .75,
          child: Column(children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text('اختر مدينتك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                autofocus: true,
                onChanged: _onChanged,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'ابحث بالعربي أو الإنجليزي: القاهرة، London، Jakarta…',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            if (_error != null) const Padding(padding: EdgeInsets.all(16), child: Text('تعذر تحميل قائمة المدن.')),
            if (_db == null && _error == null) const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
            Expanded(
              child: ListView.builder(
                itemCount: _results.length,
                itemBuilder: (context, i) {
                  final c = _results[i];
                  final country = _countries[c.countryCode] ?? c.countryCode;
                  return ListTile(
                    title: Text(c.displayName(true)),
                    subtitle: Text('${c.name} · $country', textDirection: TextDirection.ltr, textAlign: TextAlign.start),
                    onTap: () => Navigator.of(context).pop(c),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
