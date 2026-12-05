// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const reduceMotionPreferenceKey = 'reduce_motion';

/// True when the user turned on "reduce motion" inside the app. The phone's own
/// setting is honoured separately through MediaQuery.disableAnimations.
bool reduceMotionSelected = false;

final reduceMotionProvider = StateNotifierProvider<ReduceMotionController, bool>((ref) {
  return ReduceMotionController()..load();
});

class ReduceMotionController extends StateNotifier<bool> {
  ReduceMotionController() : super(false);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getBool(reduceMotionPreferenceKey) ?? false;
      reduceMotionSelected = value;
      if (mounted) state = value;
    } catch (_) {}
  }

  Future<void> set(bool value) async {
    reduceMotionSelected = value;
    state = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(reduceMotionPreferenceKey, value);
    } catch (_) {}
  }
}
