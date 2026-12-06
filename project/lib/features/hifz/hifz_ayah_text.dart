// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';

import 'tajweed.dart';

/// One ayah as text: optional hidden words, tajweed colours, the ayah number,
/// and the word the reciter is on.
///
/// Tajweed colours are painted on the letters, so the "current word" mark is a
/// background behind the word instead of another colour: the two never fight.
/// The reciter files carry no word timings, so [highlightIndex] comes from an
/// estimate (see word_timing.dart) and the UI says so.
class HifzAyahText extends StatelessWidget {
  const HifzAyahText({
    super.key,
    required this.text,
    required this.mask,
    required this.ayahNumber,
    this.highlightIndex = -1,
    this.tajweed = const [],
  });

  final String text;
  final List<bool> mask;
  final int ayahNumber;
  final int highlightIndex;
  final List<TajweedRun> tajweed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlight = TextStyle(
      backgroundColor: theme.colorScheme.primaryContainer,
    );

    // One colour per UTF-16 code unit. Every character in this text sits in the
    // basic plane, so a code unit is also a code point, which is what the
    // annotation offsets count.
    final colors = List<Color?>.filled(text.length, null);
    for (final run in tajweed) {
      final color = run.style?.color;
      if (color == null) continue;
      final end = run.end.clamp(0, text.length);
      for (var i = run.start.clamp(0, text.length); i < end; i++) {
        colors[i] = color;
      }
    }

    final children = <InlineSpan>[];
    final wordMatches = RegExp(r'\S+').allMatches(text).toList();
    for (var w = 0; w < wordMatches.length; w++) {
      final m = wordMatches[w];
      final hidden = w < mask.length && mask[w];
      if (hidden) {
        children.add(TextSpan(
          text: '${'_' * 4} ',
          style: w == highlightIndex ? highlight : null,
        ));
        continue;
      }
      final parts = <InlineSpan>[];
      var i = m.start;
      while (i < m.end) {
        final c = colors[i];
        var j = i;
        while (j < m.end && colors[j] == c) {
          j++;
        }
        parts.add(TextSpan(
          text: text.substring(i, j),
          style: c == null ? null : TextStyle(color: c),
        ));
        i = j;
      }
      children.add(TextSpan(
        children: parts,
        style: w == highlightIndex ? highlight : null,
      ));
      children.add(const TextSpan(text: ' '));
    }
    children.add(TextSpan(
      text: '﴿$ayahNumber﴾',
      style: TextStyle(color: theme.colorScheme.primary),
    ));

    return Text.rich(
      TextSpan(children: children),
      textDirection: TextDirection.rtl,
      style: theme.textTheme.titleLarge?.copyWith(height: 2.0),
    );
  }
}

/// A short key so the colours mean something.
class TajweedLegend extends StatelessWidget {
  const TajweedLegend({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      children: [
        for (final g in kTajweedGroups)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: g.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                g.labelAr,
                style: compact
                    ? theme.textTheme.labelSmall
                    : theme.textTheme.bodySmall,
              ),
            ],
          ),
      ],
    );
  }
}
