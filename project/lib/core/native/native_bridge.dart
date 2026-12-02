// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:io';

import 'package:flutter/services.dart' show MethodChannel;
import 'package:shared_preferences/shared_preferences.dart';

/// Small bridge to the Android side. Every call is best effort and does
/// nothing on other platforms or when the native side is missing.
class NativeBridge {
  static const MethodChannel _channel = MethodChannel('thakkirni/adhan_native');

  static Future<void> setKeepScreenOn(bool on) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('keepAwake', {'on': on});
    } catch (_) {}
  }

  static Future<void> refreshHomeWidget() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('updateWidget');
    } catch (_) {}
  }
}

const keepAwakePreferenceKey = 'keep_screen_awake_v1';

/// Keeps the screen on while a reading or counting screen is open. It is
/// reference counted, scoped to those screens only, and can be turned off in
/// Settings. Nothing stays on when the screen is not one of those.
class KeepAwake {
  static int _holders = 0;

  static Future<bool> enabled() async {
    try {
      return (await SharedPreferences.getInstance()).getBool(keepAwakePreferenceKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> acquire() async {
    _holders++;
    if (await enabled()) await NativeBridge.setKeepScreenOn(true);
  }

  static Future<void> release() async {
    if (_holders > 0) _holders--;
    if (_holders == 0) await NativeBridge.setKeepScreenOn(false);
  }
}
