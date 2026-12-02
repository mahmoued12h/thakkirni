// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import '../../sources/presentation/sources_screen.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/database/database_provider.dart';
import '../../search/domain/arabic_search_normalizer.dart';
import '../domain/mood_companion_content.dart';
import '../domain/mood_content_plan.dart';

class MoodCheckinCard extends ConsumerStatefulWidget {
  const MoodCheckinCard({super.key});

  @override
  ConsumerState<MoodCheckinCard> createState() => _MoodCheckinCardState();
}

class _MoodItem {
  const _MoodItem(this.kind, this.text, this.source);
  final String kind;
  final String text;
  final String source;
}

class _MoodCheckinCardState extends ConsumerState<MoodCheckinCard> {
  List<_MoodItem> _items = const [];
  bool _itemsLoading = false;
  int _itemsRequest = 0;

  static const _key = 'private_mood_checkin_v1';
  String? _selected;
  bool _loading = true;
  bool _saving = false;

  static const _options = [
    ('هادئ', 'Calm', '🌿'),
    ('ممتن', 'Grateful', '🤍'),
    ('متفائل', 'Hopeful', '☀️'),
    ('متعب', 'Tired', '🌙'),
    ('قلق', 'Worried', '🫧'),
    ('حزين', 'Sad', '💙'),
    ('مذنب', 'Guilty', '🤲'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      if (!mounted) return;
      setState(() {
        _selected = _options.any((option) => option.$2 == saved) ? saved : null;
        _loading = false;
      });
      if (_selected != null) unawaited(_loadItems(_selected!));
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save(String value) async {
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, value);
      if (mounted) setState(() => _selected = value);
      unawaited(_loadItems(value));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppStrings.of(context).isArabic
              ? 'تعذر حفظ اختيارك على هذا الجهاز.'
              : 'Could not save your check-in on this device.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Looks up sourced content for the mood from the app's own database.
  Future<void> _loadItems(String mood) async {
    final plan = moodContentPlans[mood];
    if (plan == null) return;
    final request = ++_itemsRequest;
    setState(() => _itemsLoading = true);
    final found = <_MoodItem>[];
    try {
      final db = ref.read(appDatabaseProvider);
      final ayat = await (db.select(db.quranAyahs)
            ..where((a) => a.verseKey.isIn(plan.verseKeys)))
          .get();
      final order = {for (var i = 0; i < plan.verseKeys.length; i++) plan.verseKeys[i]: i};
      ayat.sort((a, b) => (order[a.verseKey] ?? 0).compareTo(order[b.verseKey] ?? 0));
      for (final a in ayat.take(3)) {
        found.add(_MoodItem('آية', a.textUthmani, 'القرآن الكريم · ${a.verseKey}'));
      }
      final keys = plan.keywords.map(normalizeSearchText).toList();
      bool hit(String text) {
        final n = normalizeSearchText(text);
        return keys.any(n.contains);
      }
      final athkar = await (db.select(db.athkarCatalog)
            ..where((r) => r.verificationStatus.isIn(['approved', 'review_pending'])))
          .get();
      for (final r in athkar.where((r) => hit('${r.title} ${r.arabicText}')).take(2)) {
        found.add(_MoodItem('ذكر ودعاء', r.arabicText, r.sourceReference));
      }
      final hadith = await (db.select(db.hadithCatalog)
            ..where((r) => r.verificationStatus.isIn(['approved', 'review_pending'])))
          .get();
      for (final r in hadith.where((r) => hit(r.arabicText)).take(2)) {
        found.add(_MoodItem('حديث', r.arabicText, '${r.collectionReference} · ${r.grade}'));
      }
    } catch (_) {
      // Leave the list as found so far; the supportive note still shows.
    }
    if (mounted && request == _itemsRequest) {
      setState(() {
        _items = found;
        _itemsLoading = false;
      });
    }
  }

  Future<void> _clear() async {
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
      if (mounted) setState(() { _selected = null; _items = const []; });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppStrings.of(context).isArabic
              ? 'تعذر مسح الاختيار.'
              : 'Could not clear the check-in.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.favorite_outline, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(
                ar ? 'رفيقك الروحي · كيف حال قلبك؟' : 'Your spiritual companion · How are you?',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              )),
            ]),
            const SizedBox(height: 6),
            Text(
              ar
                  ? 'مساحة اختيارية لك، بلا أحكام أو تقييم. اختيارك محفوظ على جهازك فقط.'
                  : 'An optional, judgment-free check-in. Your choice stays on this device.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (_loading)
              const LinearProgressIndicator()
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _options.map((option) => ChoiceChip(
                  label: Text('${option.$3} ${ar ? option.$1 : option.$2}'),
                  selected: _selected == option.$2,
                  onSelected: _saving ? null : (_) => _save(option.$2),
                )).toList(),
              ),
            if (_selected != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ar ? 'رسالة لك' : 'A note for you',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(moodCompanionMessage(_selected!, arabic: ar)),
                    if (_itemsLoading) ...[
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(),
                    ],
                    for (final item in _items) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Theme.of(context).colorScheme.primary.withAlpha(70)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.kind, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.primary)),
                            const SizedBox(height: 4),
                            SelectableText(item.text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.7)),
                            const SizedBox(height: 4),
                            Text(item.source, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                    if (_items.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(children: [
                        Expanded(child: Text(
                          ar ? 'اختيار آلي، قيد المراجعة.' : 'Automatic picks, pending review.',
                          style: Theme.of(context).textTheme.bodySmall,
                        )),
                        const SourcesInfoButton(size: 16),
                      ]),
                    ],
                    const SizedBox(height: 8),
                    Text(ar
                        ? 'خطوة صغيرة مقترحة: اختر ذكرًا قصيرًا أو دعاءً من مكتبتك، أو خذ استراحة هادئة.'
                        : 'A gentle next step: choose a short remembrance or prayer from your library, or take a quiet break.',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: _saving ? null : _clear,
                  child: Text(ar ? 'مسح اختياري' : 'Clear check-in'),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              ar
                  ? 'هذا الرفيق يقدم دعمًا عامًا وروحيًا فقط، ولا يشخّص الحالة النفسية أو يستبدل مساعدة المختص. إذا شعرت بضيق شديد أو خطر على سلامتك، تواصل فورًا مع شخص موثوق أو خدمة طوارئ محلية.'
                  : 'This companion offers general spiritual support only; it does not assess mental health or replace professional care. If you feel severely distressed or unsafe, contact someone you trust or local emergency support.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
