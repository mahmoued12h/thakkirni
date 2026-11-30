import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vibration/vibration.dart';
import '../../../core/database/database_provider.dart';
import '../domain/dhikr_phrase.dart';

class TasbihState {
  TasbihState({DhikrPhrase? phrase, this.count = 0, this.milestone = 0})
      : phrase = phrase ?? defaultDhikrPhrases[0];
  final DhikrPhrase phrase;
  final int count;
  final int milestone;
  TasbihState copyWith({DhikrPhrase? phrase, int? count, int? milestone}) =>
      TasbihState(phrase: phrase ?? this.phrase, count: count ?? this.count,
        milestone: milestone ?? this.milestone);
}

final tasbihControllerProvider = StateNotifierProvider<TasbihController, TasbihState>((ref) {
  return TasbihController(ref);
});

class TasbihController extends StateNotifier<TasbihState> {
  TasbihController(this.ref) : super(TasbihState()) {
    unawaited(_restoreInitial());
  }

  final Ref ref;
  int _completionGeneration = 0;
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

  Future<void> _restoreInitial() async {
    final phrase = state.phrase;
    final generation = _selectionGeneration;
    final count = await ref.read(appDatabaseProvider).loadTasbihSessionCount(phrase.id);
    if (mounted && generation == _selectionGeneration && state.phrase.id == phrase.id) {
      state = state.copyWith(count: count);
    }
  }

  Future<void> selectPhrase(DhikrPhrase phrase) async {
    _completionGeneration++;
    final generation = ++_selectionGeneration;
    // Let pending writes finish so the restored count is the saved one.
    await _writeQueue;
    final restored = await ref.read(appDatabaseProvider).loadTasbihSessionCount(phrase.id);
    if (!mounted || generation != _selectionGeneration) return;
    state = TasbihState(phrase: phrase, count: restored);
    await _hapticSelect();
  }

  Future<void> increment() async {
    final now = DateTime.now();
    final last = _lastCountAt;
    if (last != null && now.difference(last) < _minCountGap) return;
    final phraseAtStart = state.phrase;
    if (state.count >= phraseAtStart.target) return;
    _lastCountAt = now;

    final next = state.count + 1;
    state = state.copyWith(count: next, milestone: next == phraseAtStart.target ? next : 0);

    _enqueueWrite(() async {
      final db = ref.read(appDatabaseProvider);
      await db.incrementDhikr(phraseAtStart.id, phraseAtStart.text);
      await db.saveTasbihSessionCount(phraseAtStart.id, next);
    });

    if (next == phraseAtStart.target) {
      await _hapticStrong();
      final generation = ++_completionGeneration;
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted || generation != _completionGeneration ||
          state.phrase.id != phraseAtStart.id || state.count < phraseAtStart.target) {
        return;
      }
      await _writeQueue;
      final db = ref.read(appDatabaseProvider);
      final custom = await db.select(db.customDhikrPhrases).get();
      if (!mounted || generation != _completionGeneration) return;
      final phrases = <DhikrPhrase>[
        ...defaultDhikrPhrases,
        ...custom.map((row) => DhikrPhrase(
          id: row.phraseId,
          text: row.phraseText,
          target: row.target,
        )),
      ];
      final currentIndex = phrases.indexWhere((phrase) => phrase.id == phraseAtStart.id);
      final nextPhrase = currentIndex < 0
          ? defaultDhikrPhrases.first
          : phrases[(currentIndex + 1) % phrases.length];
      await selectPhrase(nextPhrase);
    } else if (next % 33 == 0) {
      await _hapticMedium();
    } else {
      await _hapticSelect();
    }
  }

  Future<void> reset() async {
    _completionGeneration++;
    _selectionGeneration++;
    final phraseId = state.phrase.id;
    state = state.copyWith(count: 0, milestone: 0);
    _enqueueWrite(() => ref.read(appDatabaseProvider).saveTasbihSessionCount(phraseId, 0));
    await _hapticStrong();
  }

  // Haptics: HapticFeedback depends on the phone's "touch feedback" setting and
  // is silent when it is off, which caused the "no physical haptics" report.
  // When the device has a vibrator we also vibrate directly with a short pulse.
  Future<bool> _canVibrate() async {
    try {
      return (await Vibration.hasVibrator()) == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _pulse(int milliseconds, Future<void> Function() fallback) async {
    if (await _canVibrate()) {
      try {
        await Vibration.vibrate(duration: milliseconds);
        return;
      } catch (_) {}
    }
    await fallback();
  }

  Future<void> _hapticSelect() => _pulse(15, HapticFeedback.selectionClick);
  Future<void> _hapticMedium() => _pulse(40, HapticFeedback.lightImpact);
  Future<void> _hapticStrong() => _pulse(120, HapticFeedback.mediumImpact);
}
