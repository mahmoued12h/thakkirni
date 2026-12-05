// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

final appLocaleProvider = StateNotifierProvider<AppLocaleController, Locale>(
  (ref) => AppLocaleController()..load(),
);

class AppLocaleController extends StateNotifier<Locale> {
  AppLocaleController() : super(const Locale('ar'));

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('app_language') ?? 'ar';
    state = Locale(code == 'en' ? 'en' : 'ar');
  }

  Future<void> setLanguage(String code) async {
    final normalized = code == 'en' ? 'en' : 'ar';
    state = Locale(normalized);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', normalized);
  }
}
