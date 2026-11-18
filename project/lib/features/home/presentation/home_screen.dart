import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column;

import '../../../core/profile/profile_controller.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/thakkirni_theme.dart';
import '../../tasbih/presentation/tasbih_screen.dart';
import 'mood_checkin_card.dart';
import '../../qiyam/presentation/qiyam_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;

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
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final database = ref.watch(appDatabaseProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [AppColors.petrol, AppColors.midnight],
            ),
            border: Border.all(color: AppColors.iceBlue.withValues(alpha: .28)),
          ),
          child: Stack(
            children: [
              Positioned(left: 0, bottom: 0, child: Icon(Icons.mosque_rounded, size: 104, color: AppColors.iceBlue.withValues(alpha: .10))),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profileName == null ? greeting() : (isArabic ? 'أهلًا يا $profileName' : 'Welcome, $profileName'),
                    style: theme.textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    appText(context, 'رفيقك في الذكر والعبادة', 'Your companion for remembrance and worship'),
                    style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: .82)),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Icon(Icons.nightlight_round, color: AppColors.iceBlue, size: 19),
                      const SizedBox(width: 8),
                      Text(DateTime.now().toLocal().toString().substring(0, 10), style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _PrayerCard(onOpen: () => onNavigate(4)),
        const SizedBox(height: 12),
        _DailyHabitCard(database: database),
        const SizedBox(height: 12),
        const MoodCheckinCard(),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: Text(appText(context, 'مساحتك اليومية', 'Your daily space'), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
            Text(appText(context, 'ابدأ من هنا', 'Start here'), style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.secondary)),
          ],
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.22,
          children: [
            _ShortcutCard(icon: Icons.fingerprint_rounded, title: appText(context, 'المسبحة', 'Tasbih'), subtitle: appText(context, 'اذكر الله بقلب حاضر', 'Remember with presence'), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TasbihScreen()))),
            _ShortcutCard(icon: Icons.menu_book_rounded, title: appText(context, 'قراءة القرآن', 'Read Quran'), subtitle: appText(context, 'تابع من موضعك', 'Continue reading'), onTap: () => onNavigate(2)),
            _ShortcutCard(icon: Icons.wb_twilight_rounded, title: appText(context, 'الأذكار اليومية', 'Daily adhkar'), subtitle: appText(context, 'أذكار الصباح والمساء', 'Morning and evening'), onTap: () => onNavigate(3)),
            _ShortcutCard(icon: Icons.explore_rounded, title: appText(context, 'اتجاه القبلة', 'Qibla direction'), subtitle: appText(context, 'اعرف اتجاه القبلة', 'Find the Qibla'), onTap: () => onNavigate(5)),
            _ShortcutCard(icon: Icons.calendar_month_rounded, title: appText(context, 'التقويم الهجري', 'Hijri calendar'), subtitle: appText(context, 'تابع أيامك ومناسباتك', 'Your dates and occasions'), onTap: () => onNavigate(6)),
            _ShortcutCard(icon: Icons.nightlight_round, title: appText(context, 'قيام الليل', 'Qiyam al-Layl'), subtitle: appText(context, 'سجّل ركعاتك بهدوء', 'Log your night prayer'), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const QiyamScreen()))),
            _ShortcutCard(icon: Icons.access_time_rounded, title: appText(context, 'مواقيت الصلاة', 'Prayer times'), subtitle: appText(context, 'مواقيت وتنبيهات الصلاة', 'Prayer times and alerts'), onTap: () => onNavigate(4)),
          ],
        ),
      ],
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.petrol,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [AppColors.petrol, AppColors.navy],
          ),
          border: Border.all(color: AppColors.gold.withValues(alpha: .58), width: .8),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 30, color: AppColors.softGold),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.ivory, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 3),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.ivory.withValues(alpha: .78))),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PrayerCard extends StatelessWidget {
  const _PrayerCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.darkCard,
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          const Icon(Icons.mosque_outlined, color: AppColors.iceBlue, size: 28),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(appText(context, 'مواقيت الصلاة', 'Prayer times'),
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 4),
              Text(appText(context,
                'افتح المواقيت وحدد موقعك عند الاستخدام',
                'Open prayer times and choose location access when needed'),
                style: const TextStyle(color: Colors.white70)),
            ],
          )),
          const Icon(Icons.chevron_left_rounded, color: AppColors.iceBlue),
        ]),
      ),
    ),
  );
}
