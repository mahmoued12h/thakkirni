import 'package:flutter/material.dart';
import '../../../core/theme/thakkirni_theme.dart';

class SpiritualCompanionCard extends StatefulWidget {
  const SpiritualCompanionCard({super.key});
  @override
  State<SpiritualCompanionCard> createState() => _SpiritualCompanionCardState();
}

class _SpiritualCompanionCardState extends State<SpiritualCompanionCard> {
  String? _mood;
  static const _moods = [
    ('هادئ', 'Calm', '🌿'),
    ('محتاج طمأنينة', 'Need calm', '🤍'),
    ('مشتت', 'Distracted', '🌙'),
    ('ممتن', 'Grateful', '✨'),
  ];

  String _message(bool ar) => switch (_mood) {
    'هادئ' => ar ? 'الحمد لله على سكينة القلب. خذ لحظة شكر وابدأ يومك بذكرٍ تحبه.' : 'Alhamdulillah for a peaceful heart. Take a moment for gratitude and begin with a dhikr you love.',
    'محتاج طمأنينة' => ar ? 'لا يلزم أن تحمل كل شيء وحدك. خذ نفسًا هادئًا، وردد: ألا بذكر الله تطمئن القلوب.' : 'You do not have to carry everything at once. Breathe gently and remember Allah.',
    'مشتت' => ar ? 'ابدأ بالقليل الحاضر؛ تسبيحة واحدة بقلب حاضر خير من استعجال كثير.' : 'Begin with one mindful remembrance. Presence matters more than rushing.',
    'ممتن' => ar ? 'سمِّ نعمة واحدة تحمد الله عليها، واجعل الحمد رفيق هذه اللحظة.' : 'Name one blessing you are grateful for and let gratitude accompany this moment.',
    _ => ar ? 'أنا هنا لأرافقك بلطف. كيف حال قلبك اليوم؟ اختر شعورك لأقترح لك بداية صغيرة.' : 'I am here with you. How is your heart today? Choose a feeling and I will suggest a gentle start.',
  };

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.gold.withValues(alpha: .48)),
        boxShadow: [BoxShadow(color: AppColors.emerald.withValues(alpha: .07), blurRadius: 18, offset: const Offset(0, 7))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 46, height: 46,
            decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.gold.withValues(alpha: .16)),
            child: const Icon(Icons.favorite_rounded, color: AppColors.emerald, size: 24)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ar ? 'رفيقك الروحي' : 'Your spiritual companion', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            Text(ar ? 'مساحة صغيرة لقلبك' : 'A gentle space for your heart', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          ])),
          const Icon(Icons.auto_awesome, color: AppColors.gold),
        ]),
        const SizedBox(height: 14),
        Text(_message(ar), style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.8)),
        const SizedBox(height: 14),
        Text(ar ? 'كيف تشعر اليوم؟' : 'How are you feeling today?', style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 9),
        Wrap(spacing: 7, runSpacing: 7, children: _moods.map((mood) {
          final selected = _mood == mood.$1;
          return ChoiceChip(
            selected: selected,
            label: Text('\${mood.$3} \${ar ? mood.$1 : mood.$2}'),
            onSelected: (_) => setState(() => _mood = selected ? null : mood.$1),
            selectedColor: AppColors.gold.withValues(alpha: .24),
            side: BorderSide(color: selected ? AppColors.gold : colors.outlineVariant),
          );
        }).toList()),
      ]),
    );
  }
}
