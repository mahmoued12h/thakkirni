// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_palettes.dart';

const appThemePreferenceKey = 'app_theme_id';

final appThemeProvider =
    StateNotifierProvider<AppThemeController, AppThemeId>((ref) {
  return AppThemeController()..load();
});

class AppThemeController extends StateNotifier<AppThemeId> {
  AppThemeController() : super(AppThemeId.night);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(appThemePreferenceKey);
      final match = AppThemeId.values.where((v) => v.name == saved);
      if (match.isNotEmpty && mounted) state = match.first;
    } catch (_) {}
  }

  Future<void> select(AppThemeId id) async {
    state = id;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(appThemePreferenceKey, id.name);
    } catch (_) {}
  }
}
