import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';
import '../domain/mood_companion_content.dart';

class MoodCheckinCard extends StatefulWidget {
  const MoodCheckinCard({super.key});

  @override
  State<MoodCheckinCard> createState() => _MoodCheckinCardState();
}

class _MoodCheckinCardState extends State<MoodCheckinCard> {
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

  Future<void> _clear() async {
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
      if (mounted) setState(() => _selected = null);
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
    final selectedOption = _options.where((option) => option.$2 == _selected);
    final selectedLabel = selectedOption.isEmpty
        ? null
        : '${selectedOption.first.$3} ${ar ? selectedOption.first.$1 : selectedOption.first.$2}';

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
            if (selectedLabel != null) const SizedBox.shrink(),
          ],
        ),
      ),
    );
  }
}
