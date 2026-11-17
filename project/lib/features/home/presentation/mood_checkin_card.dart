import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/localization/app_strings.dart';

class MoodCheckinCard extends StatefulWidget {
  const MoodCheckinCard({super.key});
  @override
  State<MoodCheckinCard> createState() => _MoodCheckinCardState();
}
class _MoodCheckinCardState extends State<MoodCheckinCard> {
  static const _key = 'private_mood_checkin_v1';
  String? _selected;
  bool _loading = true;
  final _options = const [('هادئ', 'Calm', '🌿'), ('ممتن', 'Grateful', '🤍'), ('متفائل', 'Hopeful', '☀️'), ('متعب', 'Tired', '🌙'), ('قلق', 'Worried', '🫧'), ('حزين', 'Sad', '💙')];
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async { final p = await SharedPreferences.getInstance(); if (mounted) setState(() { _selected = p.getString(_key); _loading = false; }); }
  Future<void> _save(String value) async { final p = await SharedPreferences.getInstance(); await p.setString(_key, value); if (mounted) setState(() => _selected = value); }
  Future<void> _clear() async { final p = await SharedPreferences.getInstance(); await p.remove(_key); if (mounted) setState(() => _selected = null); }
  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(ar ? 'كيف حال قلبك اليوم؟' : 'How are you feeling today?', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(ar ? 'اختيارك خاص ومحفوظ على جهازك فقط. يمكنك تخطيه أو مسحه في أي وقت.' : 'Your check-in stays on this device. You can skip or clear it anytime.', style: Theme.of(context).textTheme.bodySmall),
      if (_loading) const LinearProgressIndicator() else Wrap(spacing: 8, runSpacing: 8, children: _options.map((o) => ChoiceChip(label: Text('${o.$3} ${ar ? o.$1 : o.$2}'), selected: _selected == o.$2, onSelected: (_) => _save(o.$2))).toList()),
      if (_selected != null) Align(alignment: AlignmentDirectional.centerEnd, child: TextButton(onPressed: _clear, child: Text(ar ? 'مسح اختياري' : 'Clear check-in'))),
      const SizedBox(height: 4),
      Text(ar ? 'خذ وقتك، واطلب دعم شخص تثق به إذا احتجت. هذا التسجيل ليس تشخيصًا أو بديلًا عن المساعدة المتخصصة.' : 'Take your time and reach out to someone you trust if needed. This is not a diagnosis or a substitute for professional support.', style: Theme.of(context).textTheme.bodySmall),
    ])));
  }
}
