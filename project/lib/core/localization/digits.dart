// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const digitStylePreferenceKey = 'digits_western';

/// Read by every number-formatting helper. The provider below keeps it in sync
/// and the app rebuilds when it changes.
bool westernDigitsSelected = false;

const _arabicIndic = '٠١٢٣٤٥٦٧٨٩';

/// Converts the digits in [value]: Arabic-Indic when [arabicLocale] is true and
/// the user has not chosen Western digits, otherwise Western digits.
String localizeDigits(String value, {required bool arabicLocale}) {
  final indic = arabicLocale && !westernDigitsSelected;
  return value.replaceAllMapped(RegExp(r'[0-9٠-٩]'), (m) {
    final ch = m[0]!;
    final code = ch.codeUnitAt(0);
    final n = code >= 0x0660 && code <= 0x0669 ? code - 0x0660 : code - 0x30;
    return indic ? _arabicIndic[n] : n.toString();
  });
}

final digitStyleProvider = StateNotifierProvider<DigitStyleController, bool>((ref) {
  return DigitStyleController()..load();
});

/// State is true when Western digits (0-9) are chosen.
class DigitStyleController extends StateNotifier<bool> {
  DigitStyleController() : super(false);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getBool(digitStylePreferenceKey) ?? false;
      westernDigitsSelected = value;
      if (mounted) state = value;
    } catch (_) {}
  }

  Future<void> setWestern(bool value) async {
    westernDigitsSelected = value;
    state = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(digitStylePreferenceKey, value);
    } catch (_) {}
  }
}
