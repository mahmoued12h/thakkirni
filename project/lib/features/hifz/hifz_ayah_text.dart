// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';

/// One ayah as text: optional hidden words, the ayah number, and the word the
/// reciter is on.
///
/// The reciter files carry no word timings, so [highlightIndex] comes from an
/// estimate (see word_timing.dart) and the UI says so.
class HifzAyahText extends StatelessWidget {
  const HifzAyahText({
    super.key,
    required this.words,
    required this.mask,
    required this.ayahNumber,
    this.highlightIndex = -1,
  });

  final List<String> words;
  final List<bool> mask;
  final int ayahNumber;
  final int highlightIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlight = TextStyle(
      color: theme.colorScheme.onPrimaryContainer,
      backgroundColor: theme.colorScheme.primaryContainer,
    );
    return Text.rich(
      TextSpan(children: [
        for (var w = 0; w < words.length; w++)
          TextSpan(
            text: mask[w] ? '${'_' * 4} ' : '${words[w]} ',
            style: w == highlightIndex ? highlight : null,
          ),
        TextSpan(
          text: '﴿$ayahNumber﴾',
          style: TextStyle(color: theme.colorScheme.primary),
        ),
      ]),
      textDirection: TextDirection.rtl,
      style: theme.textTheme.titleLarge?.copyWith(height: 2.0),
    );
  }
}
