// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';

import 'package:flutter/services.dart';

/// Why the on-device recogniser cannot run here.
enum TasmiUnavailable {
  /// Android below 12, where the on-device recogniser does not exist.
  androidVersion,

  /// The phone has no on-device recognition service at all.
  noService,

  /// The Arabic offline model is not installed on the phone.
  noArabicModel,

  /// The user refused the microphone permission.
  permissionDenied,

  /// Anything else, with the native message.
  other,
}

class TasmiAvailability {
  const TasmiAvailability.ok()
      : available = true,
        reason = null,
        detail = null;

  const TasmiAvailability.unavailable(this.reason, this.detail)
      : available = false;

  final bool available;
  final TasmiUnavailable? reason;
  final String? detail;
}

/// One event from the recogniser: a partial transcript while he recites, the
/// final transcript when it stops, or an error.
class TasmiEvent {
  const TasmiEvent.partial(this.words)
      : isFinal = false,
        error = null;
  const TasmiEvent.finalResult(this.words)
      : isFinal = true,
        error = null;
  const TasmiEvent.failed(this.error)
      : words = const [],
        isFinal = false;

  final List<String> words;
  final bool isFinal;
  final TasmiUnavailable? error;
}

/// Talks to Android's own speech recogniser, the on-device one only.
///
/// The app never uses the network recogniser: audio is handled by the phone's
/// on-device model and no recording is written to disk by this class.
class TasmiSpeech {
  TasmiSpeech() {
    _channel.setMethodCallHandler(_onNative);
  }

  static const MethodChannel _channel = MethodChannel('thakkirni/tasmi');

  final _events = StreamController<TasmiEvent>.broadcast();

  Stream<TasmiEvent> get events => _events.stream;

  Future<void> _onNative(MethodCall call) async {
    if (call.method != 'onTasmiEvent') return;
    final map = (call.arguments as Map?) ?? const {};
    final type = map['type'] as String? ?? '';
    final raw = map['words'];
    final words = raw is List ? [for (final w in raw) '$w'] : const <String>[];
    switch (type) {
      case 'partial':
        _events.add(TasmiEvent.partial(words));
      case 'final':
        _events.add(TasmiEvent.finalResult(words));
      case 'error':
        _events.add(TasmiEvent.failed(_reasonFrom(map['reason'] as String?)));
    }
  }

  static TasmiUnavailable _reasonFrom(String? code) => switch (code) {
        'android_version' => TasmiUnavailable.androidVersion,
        'no_service' => TasmiUnavailable.noService,
        'no_arabic_model' => TasmiUnavailable.noArabicModel,
        'permission_denied' => TasmiUnavailable.permissionDenied,
        _ => TasmiUnavailable.other,
      };

  /// Whether the phone can do this at all, without asking for the microphone.
  Future<TasmiAvailability> availability() async {
    try {
      final res = await _channel.invokeMapMethod<String, Object?>('available');
      if (res == null) {
        return const TasmiAvailability.unavailable(
            TasmiUnavailable.other, null);
      }
      if (res['ok'] == true) return const TasmiAvailability.ok();
      return TasmiAvailability.unavailable(
        _reasonFrom(res['reason'] as String?),
        res['detail'] as String?,
      );
    } on PlatformException catch (e) {
      return TasmiAvailability.unavailable(TasmiUnavailable.other, e.message);
    } on MissingPluginException {
      return const TasmiAvailability.unavailable(
          TasmiUnavailable.noService, null);
    }
  }

  /// Asks for the microphone. Returns true when it is granted.
  Future<bool> requestPermission() async {
    try {
      final ok = await _channel.invokeMethod<bool>('requestPermission');
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> start() async {
    try {
      await _channel.invokeMethod<void>('start');
    } on PlatformException catch (e) {
      _events.add(TasmiEvent.failed(_reasonFrom(e.code)));
    } on MissingPluginException {
      _events.add(const TasmiEvent.failed(TasmiUnavailable.noService));
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on PlatformException {
      // Nothing to stop.
    } on MissingPluginException {
      // Nothing to stop.
    }
  }

  Future<void> dispose() async {
    await stop();
    _channel.setMethodCallHandler(null);
    await _events.close();
  }
}
