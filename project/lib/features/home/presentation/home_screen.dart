import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/profile/profile_controller.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/thakkirni_theme.dart';
import '../../../core/widgets/thakkirni_logo.dart';
import '../../tasbih/presentation/tasbih_screen.dart';
import 'spiritual_companion_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  String greeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'صباح النور والذكر';
    if (hour < 17) return 'نهارك طاعة وطمأنينة';
    return 'مساء الطمأنينة';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final profileName = ref.watch(profileNameProvider);
    return ListView(padding: const EdgeInsets.all(18), children: [
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            profileName == null
                ? greeting()
                : (Localizations.localeOf(context).languageCode == 'ar'
                    ? 'أهلًا يا $profileName، ${greeting()}'
                    : 'Welcome, $profileName. ${greeting()}'),
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: AppColors.emerald),
          ),
          const SizedBox(height: 5), Text(appText(context, 'اجعل لسانك رطبًا بذكر الله', 'Keep your tongue moist with the remembrance of Allah'), style: theme.textTheme.bodyMedium),
          Text(DateTime.now().toLocal().toString().substring(0, 10), style: theme.textTheme.labelMedium),
        ])),
        const ThakkirniLogo(size: 62),
      ]),
      const SizedBox(height: 18),
      _PrayerCard(),
      const SizedBox(height: 18),
      _TasbihHero(),
      const SizedBox(height: 20),
      const SpiritualCompanionCard(),
      const SizedBox(height: 20),

    ]);
  }


}

class _PrayerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card(color: AppColors.emerald, child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(appText(context, 'الصلاة القادمة', 'Next prayer'), style: TextStyle(color: Colors.white70)), Text(appText(context, 'المواقيت تحتاج تحديد موقعك', 'Prayer times need your location'), style: TextStyle(color: Colors.white70, fontSize: 11))]),
    const SizedBox(height: 8), const Text('--:--:--', style: TextStyle(color: AppColors.softGold, fontSize: 34, fontWeight: FontWeight.bold)),
    Text(appText(context, 'فعّل الموقع لحساب الأذان بدقة', 'Enable location for accurate prayer times'), style: TextStyle(color: Colors.white)),
    const SizedBox(height: 12), Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
      _MiniTime(label: appText(context, 'الفجر', 'Fajr'), time: '--:--'), _MiniTime(label: appText(context, 'الشروق', 'Sunrise'), time: '--:--'), _MiniTime(label: appText(context, 'الظهر', 'Dhuhr'), time: '--:--'), _MiniTime(label: appText(context, 'الغروب', 'Sunset'), time: '--:--'),
    ]),
  ])));
}

class _MiniTime extends StatelessWidget {
  const _MiniTime({required this.label, required this.time});
  final String label; final String time;
  @override
  Widget build(BuildContext context) => Column(children: [Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)), Text(time, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))]);
}

class _TasbihHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card(color: AppColors.emerald, child: Padding(padding: const EdgeInsets.all(18), child: Column(children: [
    const Text('سبّح واطمئن', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 4), const Text('سبحان الله', style: TextStyle(color: AppColors.softGold, fontSize: 18)),
    const SizedBox(height: 14),
    InkWell(borderRadius: BorderRadius.circular(100), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TasbihScreen())), child: Container(width: 112, height: 112, decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.gold, boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: .3), blurRadius: 18)]), child: const Center(child: Text('ابدأ', style: TextStyle(color: AppColors.emerald, fontSize: 25, fontWeight: FontWeight.bold))))),
    const SizedBox(height: 8), Text(appText(context, 'افتح السبحة وسجّل ذكرك اليوم', 'Open the tasbih and log your remembrance today'), style: TextStyle(color: Colors.white70)),
  ])));
}
