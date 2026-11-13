import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/thakkirni_theme.dart';
import '../../tasbih/domain/dhikr_phrase.dart';
import '../../tasbih/presentation/tasbih_controller.dart';
import '../../tasbih/presentation/tasbih_screen.dart';

class _MoodContent {
  const _MoodContent({
    required this.label,
    required this.emoji,
    required this.ayah,
    required this.reference,
    required this.reflection,
    required this.dhikr,
    required this.target,
    this.dua,
    this.duaReference,
  });

  final String label;
  final String emoji;
  final String ayah;
  final String reference;
  final String reflection;
  final String dhikr;
  final int target;
  final String? dua;
  final String? duaReference;
}

const _moods = <_MoodContent>[
  _MoodContent(
    label: 'محتاج طمأنينة', emoji: '🌿',
    ayah: 'أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
    reference: 'سورة الرعد، الآية ٢٨',
    reflection: 'خذ لحظة هادئة، وردّد الذكر بتأنٍ دون استعجال.',
    dhikr: 'لا إله إلا الله', target: 33,
    dua: 'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْجُبْنِ وَالْبُخْلِ، وَضَلَعِ الدَّيْنِ وَغَلَبَةِ الرِّجَالِ.',
    duaReference: 'صحيح البخاري، حديث ٦٣٦٩',
  ),
  _MoodContent(
    label: 'شاكر لنعم الله', emoji: '🤲',
    ayah: 'لَئِنْ شَكَرْتُمْ لَأَزِيدَنَّكُمْ',
    reference: 'سورة إبراهيم، الآية ٧',
    reflection: 'استحضر نعمة واحدة واشكر الله عليها بقلب حاضر.',
    dhikr: 'الحمد لله', target: 33,
    dua: 'رَبِّ أَوْزِعْنِي أَنْ أَشْكُرَ نِعْمَتَكَ الَّتِي أَنْعَمْتَ عَلَيَّ.',
    duaReference: 'سورة النمل، الآية ١٩',
  ),
  _MoodContent(
    label: 'مهموم أو قلق', emoji: '🌧️',
    ayah: 'حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ',
    reference: 'سورة آل عمران، الآية ١٧٣',
    reflection: 'فوّض أمرك إلى الله، وخذ بالأسباب الممكنة خطوة خطوة.',
    dhikr: 'أستغفر الله وأتوب إليه', target: 100,
    dua: 'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْجُبْنِ وَالْبُخْلِ، وَضَلَعِ الدَّيْنِ وَغَلَبَةِ الرِّجَالِ.',
    duaReference: 'صحيح البخاري، حديث ٦٣٦٩',
  ),
  _MoodContent(
    label: 'أبحث عن البركة والتوفيق', emoji: '✨',
    ayah: 'وَمَنْ يَتَّقِ اللَّهَ يَجْعَلْ لَهُ مَخْرَجًا ۝ وَيَرْزُقْهُ مِنْ حَيْثُ لَا يَحْتَسِبُ',
    reference: 'سورة الطلاق، الآيتان ٢–٣',
    reflection: 'اجمع بين التقوى والدعاء والعمل، واسأل الله التيسير.',
    dhikr: 'لا حول ولا قوة إلا بالله', target: 33,
    dua: 'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ.',
    duaReference: 'سورة البقرة، الآية ٢٠١',
  ),
  _MoodContent(
    label: 'بداية بهمة عالية', emoji: '☀️',
    ayah: 'فَإِذَا فَرَغْتَ فَانْصَبْ ۝ وَإِلَىٰ رَبِّكَ فَارْغَبْ',
    reference: 'سورة الشرح، الآيتان ٧–٨',
    reflection: 'ابدأ بنية صالحة، وخذ بأسباب الإنجاز مع الاستعانة بالله.',
    dhikr: 'سبحان الله وبحمده', target: 100,
    dua: 'رَبِّ اشْرَحْ لِي صَدْرِي ۝ وَيَسِّرْ لِي أَمْرِي.',
    duaReference: 'سورة طه، الآيتان ٢٥–٢٦',
  ),
];

class SpiritualCompanionCard extends ConsumerWidget {
  const SpiritualCompanionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('رفيقك الروحي: كيف حال قلبك الآن؟',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text('اختر ما يعبّر عن حالك، وسنقترح عليك آية وذكرًا مناسبين.',
          style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _moods.map((mood) => ActionChip(
            avatar: Text(mood.emoji),
            label: Text(mood.label),
            onPressed: () => _showMood(context, ref, mood),
          )).toList(),
        ),
      ],
    );
  }

  void _showMood(BuildContext context, WidgetRef ref, _MoodContent mood) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('${mood.emoji} ${mood.label}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              const Text('آية تتدبرها', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.emerald)),
              const SizedBox(height: 8),
              Text('﴿${mood.ayah}﴾',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(height: 2.0)),
              Text(mood.reference, textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              Text(mood.reflection, textAlign: TextAlign.center),
              if (mood.dua != null) ...[
                const SizedBox(height: 16),
                const Text('دعاء', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.emerald)),
                const SizedBox(height: 6),
                Text(mood.dua!, textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.8)),
                Text(mood.duaReference ?? '', textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.fingerprint),
                label: Text('ابدأ الذكر: ${mood.dhikr}'),
                onPressed: () async {
                  await ref.read(tasbihControllerProvider.notifier).selectPhrase(
                    DhikrPhrase(id: 'mood_${mood.label}', text: mood.dhikr, target: mood.target),
                  );
                  if (!sheetContext.mounted) return;
                  Navigator.pop(sheetContext);
                  Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const TasbihScreen(),
                  ));
                },
              ),
              const SizedBox(height: 4),
              Text('الآيات من المصحف الشريف؛ والأدعية موثقة بالمراجع المذكورة.',
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}
