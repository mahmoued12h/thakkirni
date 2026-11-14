import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    unawaited(_restoreCount(state.phrase));
  }

  Future<void> _restoreCount(DhikrPhrase phrase) async {
    final count = await ref.read(appDatabaseProvider).loadTasbihSessionCount(phrase.id);
    if (mounted && state.phrase.id == phrase.id) {
      state = state.copyWith(count: count);
    }
  }
  final Ref ref;
  int _completionGeneration = 0;

  Future<void> selectPhrase(DhikrPhrase phrase) async {
    _completionGeneration++;
    state = TasbihState(phrase: phrase);
    final restored = await ref.read(appDatabaseProvider).loadTasbihSessionCount(phrase.id);
    if (mounted && state.phrase.id == phrase.id) {
      state = state.copyWith(count: restored);
    }
    await HapticFeedback.selectionClick();
  }

  Future<void> increment() async {
    if (state.count >= state.phrase.target) return;
    final phraseAtStart = state.phrase;
    final next = state.count + 1;
    state = state.copyWith(count: next, milestone: next == state.phrase.target ? next : 0);
    final db = ref.read(appDatabaseProvider);
    await db.incrementDhikr(state.phrase.id, state.phrase.text);
    await db.saveTasbihSessionCount(state.phrase.id, next);
    if (next == phraseAtStart.target) {
      await HapticFeedback.mediumImpact();
      final generation = ++_completionGeneration;
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted || generation != _completionGeneration ||
          state.phrase.id != phraseAtStart.id || state.count < phraseAtStart.target) {
        return;
      }
      final custom = await db.select(db.customDhikrPhrases).get();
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
      await HapticFeedback.lightImpact();
    } else {
      await HapticFeedback.selectionClick();
    }
  }

  Future<void> reset() async {
    _completionGeneration++;
    state = state.copyWith(count: 0, milestone: 0);
    await ref.read(appDatabaseProvider).saveTasbihSessionCount(state.phrase.id, 0);
    await HapticFeedback.mediumImpact();
  }
}
