// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final profileNameProvider =
    StateNotifierProvider<ProfileNameController, String?>(
  (ref) => ProfileNameController()..load(),
);

class ProfileNameController extends StateNotifier<String?> {
  ProfileNameController() : super(null);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('profile_name')?.trim();
    state = (saved == null || saved.isEmpty) ? null : saved;
  }

  Future<void> setName(String? value) async {
    final normalized = value?.trim();
    final prefs = await SharedPreferences.getInstance();
    if (normalized == null || normalized.isEmpty) {
      await prefs.remove('profile_name');
      state = null;
    } else {
      await prefs.setString('profile_name', normalized);
      state = normalized;
    }
  }
}
