// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';

import '../../../core/widgets/keep_awake_scope.dart';
import '../../athkar/presentation/athkar_screen.dart';
import '../../prayers/presentation/prayers_screen.dart';
import '../../qibla/presentation/qibla_screen.dart';
import '../../tasbih/presentation/tasbih_screen.dart';

/// A tab that holds two screens behind a segmented switch. Only the selected
/// screen is built, so sensors and timers of the hidden one are not running.
class _TwoSegmentTab extends StatelessWidget {
  const _TwoSegmentTab({required this.selected, required this.labels, required this.builders});
  final ValueNotifier<int> selected;
  final List<String> labels;
  final List<Widget Function()> builders;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: selected,
      builder: (context, value, _) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (var i = 0; i < labels.length; i++) ButtonSegment(value: i, label: Text(labels[i])),
                ],
                selected: {value},
                onSelectionChanged: (s) => selected.value = s.first,
              ),
            ),
          ),
          Expanded(child: builders[value]()),
        ],
      ),
    );
  }
}

class PrayerTab extends StatelessWidget {
  const PrayerTab({super.key, required this.selected});
  final ValueNotifier<int> selected;

  @override
  Widget build(BuildContext context) => _TwoSegmentTab(
        selected: selected,
        labels: const ['المواقيت والأذان', 'القبلة'],
        builders: [() => const PrayersScreen(), () => const QiblaScreen()],
      );
}

class AthkarTasbihTab extends StatelessWidget {
  const AthkarTasbihTab({super.key, required this.selected, required this.active});
  final ValueNotifier<int> selected;

  /// True while this bottom-bar tab is the visible one.
  final bool active;

  @override
  Widget build(BuildContext context) => _TwoSegmentTab(
        selected: selected,
        labels: const ['الأذكار', 'التسبيح'],
        builders: [
          () => const AthkarScreen(),
          () => KeepAwakeScope(active: active, child: TasbihScreen(isActive: active)),
        ],
      );
}
