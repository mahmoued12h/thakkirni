// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';
import '../../sources/presentation/sources_screen.dart';
import '../data/mood_content_repository.dart';
import '../domain/mood_companion_content.dart';
import 'companion_settings_screen.dart';

/// Shared with the home card so both read the same saved choice.
const companionMoodPrefKey = 'private_mood_checkin_v1';

/// The check-in view: the note for the chosen state plus a short, sourced list
/// of verses and remembrances from the app's own library.
class CompanionScreen extends ConsumerStatefulWidget {
  const CompanionScreen({super.key, this.initialMood});

  final String? initialMood;

  @override
  ConsumerState<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends ConsumerState<CompanionScreen> {
  String? _mood;
  List<MoodContentItem> _items = const [];
  bool _loading = false;
  bool _arabic = true;
  bool _started = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _mood = widget.initialMood;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _arabic = AppStrings.of(context).isArabic;
    if (!_started) {
      _started = true;
      final mood = _mood;
      if (mood != null) unawaited(_load(mood));
    }
  }

  Future<void> _load(String mood) async {
    final request = ++_request;
    setState(() => _loading = true);
    List<MoodContentItem> items;
    try {
      items = await loadMoodContent(ref, mood, arabic: _arabic);
    } catch (_) {
      items = const [];
    }
    if (!mounted || request != _request) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _select(String mood) async {
    setState(() => _mood = mood);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(companionMoodPrefKey, mood);
    } catch (_) {
      // The choice still applies for this visit.
    }
    if (mounted) await _load(mood);
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    final theme = Theme.of(context);
    final mood = _mood;
    return Scaffold(
      appBar: AppBar(
        title: Text(ar ? 'الرفيق الروحي' : 'Spiritual companion'),
        actions: [
          IconButton(
            tooltip: ar ? 'إعدادات الرفيق' : 'Companion settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const CompanionSettingsScreen(),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            ar ? 'كيف حال قلبك الآن؟' : 'How is your heart right now?',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ar ? 'اختياري، بلا حساب وبلا تتبع. اختيارك محفوظ على جهازك فقط.' : 'Optional, with no account and no tracking. Your choice stays on this device.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: moodOptions
                .map(
                  (option) => ChoiceChip(
                    label: Text('${option.$3} ${ar ? option.$1 : option.$2}'),
                    selected: mood == option.$2,
                    onSelected: (_) => _select(option.$2),
                  ),
                )
                .toList(),
          ),
          if (mood == null) ...[
            const SizedBox(height: 24),
            Text(
              ar ? 'اختر ما تشعر به لتظهر لك آية وذكر ودعاء من مكتبة التطبيق.' : 'Pick how you feel to see a verse and a remembrance from the app\'s library.',
              style: theme.textTheme.bodyMedium,
            ),
          ] else ...[
            const SizedBox(height: 16),
            _Panel(
              title: ar ? 'رسالة لك' : 'A note for you',
              child: Text(moodCompanionMessage(mood, arabic: ar)),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: LinearProgressIndicator(),
              ),
            for (final item in _items) ...[
              const SizedBox(height: 10),
              _ItemPanel(item: item),
            ],
            if (!_loading && _items.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ar ? 'اختيار آلي من مكتبة التطبيق، قيد المراجعة.' : 'Automatically picked from the app\'s library, pending review.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SourcesInfoButton(size: 16),
                ],
              ),
            ],
            const SizedBox(height: 12),
            _Panel(
              title: ar ? 'خطوة صغيرة مقترحة' : 'A gentle next step',
              child: Text(
                ar ? 'اقرأ الذكر مرة واحدة، أو افتح مكتبتك لاختيار دعاء آخر.' : 'Read one remembrance once, or open your library to choose another.',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              ar
                  ? 'هذا الرفيق يقدم دعمًا عامًا وروحيًا فقط، ولا يفتي ولا يشخّص الحالة النفسية ولا يستبدل مساعدة المختص. إذا شعرت بضيق شديد أو خطر على سلامتك، تواصل فورًا مع شخص موثوق أو خدمة طوارئ محلية.'
                  : 'This companion offers general spiritual support only. It does not issue religious rulings, assess mental health or replace professional care. If you feel severely distressed or unsafe, contact someone you trust or local emergency support.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          child,
        ],
      ),
    );
  }
}

/// One sourced item. Long hadith texts are clamped so the list stays short,
/// and can be opened in full without changing a word of them.
class _ItemPanel extends StatefulWidget {
  const _ItemPanel({required this.item});
  final MoodContentItem item;

  @override
  State<_ItemPanel> createState() => _ItemPanelState();
}

class _ItemPanelState extends State<_ItemPanel> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ar = AppStrings.of(context).isArabic;
    final long = widget.item.text.length > 240;
    return _Panel(
      title: widget.item.kind,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            widget.item.text,
            maxLines: long && !_expanded ? 6 : null,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.8),
          ),
          if (long)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(
                  _expanded
                      ? (ar ? 'أقل' : 'Less')
                      : (ar ? 'اقرأه كاملًا' : 'Read it in full'),
                ),
              ),
            ),
          const SizedBox(height: 6),
          Text(widget.item.source, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
