// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';
import '../../../core/database/database_provider.dart';
import '../domain/dhikr_phrase.dart';

class TasbihState {
  TasbihState({DhikrPhrase? phrase, this.count = 0, this.milestone = 0, this.laps = 0, this.total = 0})
      : phrase = phrase ?? defaultDhikrPhrases[0];
  final DhikrPhrase phrase;
  final int count;
  final int milestone;

  /// Rounds of this dhikr completed today.
  final int laps;

  /// All counts of this dhikr logged today, across rounds.
  final int total;
  TasbihState copyWith({DhikrPhrase? phrase, int? count, int? milestone, int? laps, int? total}) =>
      TasbihState(phrase: phrase ?? this.phrase, count: count ?? this.count,
        milestone: milestone ?? this.milestone, laps: laps ?? this.laps, total: total ?? this.total);
}

final tasbihControllerProvider = StateNotifierProvider<TasbihController, TasbihState>((ref) {
  return TasbihController(ref);
});

class TasbihController extends StateNotifier<TasbihState> {
  TasbihController(this.ref) : super(TasbihState()) {
    unawaited(_restoreInitial());
  }

  final Ref ref;
  int _selectionGeneration = 0;

  /// Touch and shake both call [increment]. One physical gesture can fire both,
  /// so any two counts closer than this gap are treated as the same gesture.
  static const Duration _minCountGap = Duration(milliseconds: 120);
  DateTime? _lastCountAt;

  /// Database writes run strictly in order so a fast sequence of taps can never
  /// save a count under a different phrase or out of order.
  Future<void> _writeQueue = Future<void>.value();

  void _enqueueWrite(Future<void> Function() job) {
    _writeQueue = _writeQueue.then((_) => job()).catchError((Object _) {});
  }

  /// A default dhikr the user edited keeps its id (so logs stay together) and
  /// takes its text and target from an 'ovr_<id>' row in CustomDhikrPhrases.
  Future<DhikrPhrase> applyOverride(DhikrPhrase phrase) async {
    if (!defaultDhikrPhrases.any((d) => d.id == phrase.id)) return phrase;
    final db = ref.read(appDatabaseProvider);
    final row = await (db.select(db.customDhikrPhrases)..where((t) => t.phraseId.equals('ovr_${phrase.id}'))).getSingleOrNull();
    if (row == null) return phrase;
    return DhikrPhrase(id: phrase.id, text: row.phraseText, target: row.target);
  }

  Future<void> _restoreInitial() async {
    final phrase = await applyOverride(state.phrase);
    final generation = _selectionGeneration;
    final db = ref.read(appDatabaseProvider);
    final count = await db.loadTasbihSessionCount(phrase.id);
    final total = await db.todayDhikrTotal(phrase.id);
    if (mounted && generation == _selectionGeneration && state.phrase.id == phrase.id) {
      state = state.copyWith(phrase: phrase, count: count, laps: total ~/ phrase.target, total: total);
    }
  }

  Future<void> selectPhrase(DhikrPhrase chosen) async {
    final phrase = await applyOverride(chosen);
    final generation = ++_selectionGeneration;
    // Let pending writes finish so the restored count is the saved one.
    await _writeQueue;
    final db = ref.read(appDatabaseProvider);
    final restored = await db.loadTasbihSessionCount(phrase.id);
    final total = await db.todayDhikrTotal(phrase.id);
    if (!mounted || generation != _selectionGeneration) return;
    state = TasbihState(phrase: phrase, count: restored, laps: total ~/ phrase.target, total: total);
    await _hapticSelect();
  }

  DateTime? _roundDoneAt;

  /// [fromBead] counts are one per bead that physically passes the marker, so
  /// they skip the double-gesture gap that protects tap and shake counting.
  /// When a round is complete the next count starts a new round at 1 with the
  /// same dhikr (laps are counted); the dhikr only changes from the picker.
  Future<void> increment({bool fromBead = false}) async {
    final now = DateTime.now();
    final last = _lastCountAt;
    if (!fromBead && last != null && now.difference(last) < _minCountGap) return;
    // Beads still flying after the round ended must not leak into the next round.
    final done = _roundDoneAt;
    if (done != null && now.difference(done) < const Duration(milliseconds: 600)) return;
    final phraseAtStart = state.phrase;
    _lastCountAt = now;

    final base = state.count >= phraseAtStart.target ? 0 : state.count;
    final next = base + 1;
    final completed = next >= phraseAtStart.target;
    state = state.copyWith(
      count: next,
      milestone: completed ? next : 0,
      laps: completed ? state.laps + 1 : state.laps,
      total: state.total + 1,
    );

    _enqueueWrite(() async {
      final db = ref.read(appDatabaseProvider);
      await db.incrementDhikr(phraseAtStart.id, phraseAtStart.text);
      await db.saveTasbihSessionCount(phraseAtStart.id, next);
    });

    if (completed) {
      _roundDoneAt = now;
      await _hapticStrong();
      await Future<void>.delayed(const Duration(milliseconds: 140));
      await _hapticStrong();
    } else if (next % 33 == 0) {
      await _hapticMedium();
    } else {
      await _hapticSelect();
    }
  }

  Future<void> reset() async {
    _selectionGeneration++;
    final phraseId = state.phrase.id;
    state = state.copyWith(count: 0, milestone: 0);
    _enqueueWrite(() => ref.read(appDatabaseProvider).saveTasbihSessionCount(phraseId, 0));
    await _hapticStrong();
  }

  /// Preference key shared with the tasbih screen toggle.
  static const hapticsPreferenceKey = 'tasbih_haptics_enabled';

  bool? _hasVibrator;
  bool? _hasAmplitude;

  Future<bool> _hapticsEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(hapticsPreferenceKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  // Haptics: very short pulses (15 ms) are below what many phone motors can
  // render, which is why taps felt silent. Use a clearly perceptible pulse with
  // explicit strength when the motor supports it, and also ask the OS for its
  // own haptic feedback (silent only when the phone's touch feedback is off).
  Future<void> _pulse(int milliseconds, int amplitude, Future<void> Function() fallback) async {
    if (!await _hapticsEnabled()) return;
    try {
      _hasVibrator ??= (await Vibration.hasVibrator()) == true;
      if (_hasVibrator == true) {
        _hasAmplitude ??= (await Vibration.hasAmplitudeControl()) == true;
        if (_hasAmplitude == true) {
          await Vibration.vibrate(duration: milliseconds, amplitude: amplitude);
        } else {
          await Vibration.vibrate(duration: milliseconds);
        }
      }
    } catch (error) {
      debugPrint('Tasbih vibration failed: $error');
    }
    try {
      await fallback();
    } catch (_) {}
  }

  Future<void> _hapticSelect() => _pulse(40, 170, HapticFeedback.selectionClick);
  Future<void> _hapticMedium() => _pulse(80, 220, HapticFeedback.lightImpact);
  Future<void> _hapticStrong() => _pulse(180, 255, HapticFeedback.mediumImpact);
}
