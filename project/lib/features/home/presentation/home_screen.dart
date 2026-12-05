// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import '../../../core/widgets/keep_awake_scope.dart';
import '../../../core/theme/app_palettes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column;

import '../../../core/profile/profile_controller.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../tasbih/presentation/tasbih_screen.dart';
import '../../stats/weekly_stats_screen.dart';
import 'mood_checkin_card.dart';
import '../../qiyam/presentation/qiyam_screen.dart';
import '../../prayers/presentation/prayer_providers.dart';
import '../../prayers/domain/prayer_schedule.dart';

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
            gradient:  LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [context.pal.heroA, context.pal.heroB],
            ),
            border: Border.all(color: context.pal.onHero.withValues(alpha: .28)),
          ),
          child: Stack(
            children: [
              Positioned(left: 0, bottom: 0, child: Icon(Icons.mosque_rounded, size: 104, color: context.pal.onHero.withValues(alpha: .10))),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profileName == null ? greeting() : (isArabic ? 'أهلًا يا $profileName' : 'Welcome, $profileName'),
                    style: theme.textTheme.titleLarge?.copyWith(color: context.pal.onHero, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    appText(context, 'رفيقك في الذكر والعبادة', 'Your companion for remembrance and worship'),
                    style: theme.textTheme.bodyMedium?.copyWith(color: context.pal.onHero.withValues(alpha: .82)),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                       Icon(Icons.nightlight_round, color: context.pal.onHero, size: 19),
                      const SizedBox(width: 8),
                      Text(DateTime.now().toLocal().toString().substring(0, 10), style:  TextStyle(color: context.pal.onHeroMuted)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 120,
          child: Row(children: [
            Expanded(child: _ShortcutCard(icon: Icons.menu_book_rounded, title: appText(context, 'أكمل قراءتك', 'Continue reading'), subtitle: appText(context, 'افتح المصحف من آخر موضع', 'Open the Mushaf where you stopped'), onTap: () => onNavigate(2))),
            const SizedBox(width: 10),
            Expanded(child: _ShortcutCard(icon: Icons.wb_twilight_rounded, title: appText(context, 'أذكار اليوم', 'Today’s adhkar'), subtitle: appText(context, 'الصباح والمساء', 'Morning and evening'), onTap: () => onNavigate(3))),
          ]),
        ),
        const SizedBox(height: 12),
        _PrayerCard(),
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
            _ShortcutCard(icon: Icons.fingerprint_rounded, title: appText(context, 'المسبحة', 'Tasbih'), subtitle: appText(context, 'اذكر الله بقلب حاضر', 'Remember with presence'), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const KeepAwakeScope(active: true, child: TasbihScreen())))),
            _ShortcutCard(icon: Icons.menu_book_rounded, title: appText(context, 'قراءة القرآن', 'Read Quran'), subtitle: appText(context, 'تابع من موضعك', 'Continue reading'), onTap: () => onNavigate(2)),
            _ShortcutCard(icon: Icons.wb_twilight_rounded, title: appText(context, 'الأذكار اليومية', 'Daily adhkar'), subtitle: appText(context, 'أذكار الصباح والمساء', 'Morning and evening'), onTap: () => onNavigate(3)),
            _ShortcutCard(icon: Icons.explore_rounded, title: appText(context, 'اتجاه القبلة', 'Qibla direction'), subtitle: appText(context, 'اعرف اتجاه القبلة', 'Find the Qibla'), onTap: () => onNavigate(5)),
            _ShortcutCard(icon: Icons.calendar_month_rounded, title: appText(context, 'التقويم الهجري', 'Hijri calendar'), subtitle: appText(context, 'تابع أيامك ومناسباتك', 'Your dates and occasions'), onTap: () => onNavigate(6)),
            _ShortcutCard(icon: Icons.nightlight_round, title: appText(context, 'قيام الليل', 'Qiyam al-Layl'), subtitle: appText(context, 'سجّل ركعاتك بهدوء', 'Log your night prayer'), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const QiyamScreen()))),
            _ShortcutCard(icon: Icons.access_time_rounded, title: appText(context, 'مواقيت الصلاة', 'Prayer times'), subtitle: appText(context, 'مواقيت وتنبيهات الصلاة', 'Prayer times and alerts'), onTap: () => onNavigate(4)),
            _ShortcutCard(icon: Icons.insights_rounded, title: appText(context, 'إحصائياتي', 'My stats'), subtitle: appText(context, 'تابع أسبوعك', 'Follow your week'), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const WeeklyStatsScreen()))),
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
    color: context.pal.heroA,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          gradient:  LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [context.pal.heroA, context.pal.heroB],
          ),
          border: Border.all(color: context.pal.onHero.withValues(alpha: .58), width: .8),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, size: 30, color: context.pal.onHero),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: context.pal.onHero, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 3),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: context.pal.onHero.withValues(alpha: .78))),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PrayerCard extends ConsumerWidget {
  const _PrayerCard();

  String _formatTime(DateTime value, bool isArabic) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour < 12 ? (isArabic ? 'ص' : 'AM') : (isArabic ? 'م' : 'PM');
    final raw = '${hour.toString().padLeft(2, '0')}:$minute $suffix';
    if (!isArabic) return raw;
    return raw.replaceAll('0', '٠').replaceAll('1', '١').replaceAll('2', '٢').replaceAll('3', '٣').replaceAll('4', '٤').replaceAll('5', '٥').replaceAll('6', '٦').replaceAll('7', '٧').replaceAll('8', '٨').replaceAll('9', '٩');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(prayerScheduleProvider);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Card(
      color: context.pal.heroB,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: schedule.when(
          loading: () =>  Row(children: [
            Icon(Icons.location_searching, color: context.pal.onHero),
            SizedBox(width: 10),
            Expanded(child: Text('جارٍ حساب مواقيت الصلاة…', style: TextStyle(color: context.pal.onHeroMuted))),
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          ]),
          error: (_, __) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                 Icon(Icons.mosque_outlined, color: context.pal.onHero),
                const SizedBox(width: 8),
                Expanded(child: Text(appText(context, 'مواقيت الصلاة', 'Prayer times'), style:  TextStyle(fontWeight: FontWeight.bold, color: context.pal.onHero))),
                TextButton(
                  onPressed: () => ref.invalidate(prayerScheduleProvider),
                  child: Text(appText(context, 'تفعيل الموقع', 'Enable location')),
                ),
              ]),
              Text(appText(context, 'اسمح بالموقع لحساب المواقيت بدقة على جهازك', 'Allow location to calculate accurate prayer times on your device'), style:  TextStyle(color: context.pal.onHeroMuted)),
            ],
          ),
          data: (value) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                 Icon(Icons.mosque_outlined, color: context.pal.onHero),
                const SizedBox(width: 8),
                Expanded(child: Text(appText(context, 'الصلاة القادمة', 'Next prayer'), style:  TextStyle(fontWeight: FontWeight.bold, color: context.pal.onHero))),
                Text(value.coordinatesLabel, style:  TextStyle(color: context.pal.onHero.withValues(alpha: .6), fontSize: 10)),
              ]),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: Text(
                    isArabic ? value.nextPrayer.arabicName : switch (value.nextPrayer.name) {
                      PrayerName.fajr => 'Fajr', PrayerName.sunrise => 'Sunrise',
                      PrayerName.dhuhr => 'Dhuhr', PrayerName.asr => 'Asr',
                      PrayerName.maghrib => 'Maghrib', PrayerName.isha => 'Isha',
                    },
                    style:  TextStyle(color: context.pal.onHero, fontSize: 25, fontWeight: FontWeight.w700),
                  )),
                  Text(_formatTime(value.nextPrayer.time, isArabic), textDirection: TextDirection.ltr, style:  TextStyle(color: context.pal.onHero, fontSize: 22, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 4),
              Text(appText(context, 'المواقيت محسوبة محليًا حسب موقعك', 'Times calculated locally for your location'), style:  TextStyle(color: context.pal.onHeroMuted, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}


class _DailyHabitCard extends StatelessWidget {
  const _DailyHabitCard({required this.database});

  final AppDatabase database;

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  int _streak(List<AthkarCatalogData> items, List<AthkarProgressData> progress) {
    if (items.isEmpty) return 0;
    final requiredIds = items.map((item) => item.itemId).toSet();
    final completedByDate = <String, Set<String>>{};
    for (final row in progress) {
      if (requiredIds.contains(row.itemId) && row.remaining <= 0) {
        completedByDate.putIfAbsent(row.dateKey, () => <String>{}).add(row.itemId);
      }
    }

    bool completed(DateTime date) =>
        (completedByDate[_dateKey(date)] ?? const <String>{}).containsAll(requiredIds);

    var cursor = DateTime.now();
    if (!completed(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var count = 0;
    while (completed(cursor)) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catalogStream = (database.select(database.athkarCatalog)
          ..where((row) => row.verificationStatus.equals('approved') &
              row.category.isIn(const ['morning', 'evening'])))
        .watch();
    return StreamBuilder<List<AthkarCatalogData>>(
      stream: catalogStream,
      builder: (context, catalogSnapshot) {
        if (catalogSnapshot.hasError) return const SizedBox.shrink();
        if (!catalogSnapshot.hasData) {
          return const Card(child: Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ));
        }
        final items = catalogSnapshot.data!;
        if (items.isEmpty) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome_outlined, color: theme.colorScheme.secondary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'سيظهر إنجاز أذكار الصباح والمساء هنا بعد اعتماد محتواها وإتاحته داخل التطبيق.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return StreamBuilder<List<AthkarProgressData>>(
          stream: database.select(database.athkarProgress).watch(),
          builder: (context, progressSnapshot) {
            if (!progressSnapshot.hasData) {
              return const Card(child: Padding(
                padding: EdgeInsets.all(16),
                child: LinearProgressIndicator(),
              ));
            }
            final progressRows = progressSnapshot.data!;
            final today = _dateKey(DateTime.now());
            final todayRows = <String, int>{
              for (final row in progressRows.where((row) => row.dateKey == today))
                row.itemId: row.remaining,
            };
            final completedCount = items.where((item) =>
                (todayRows[item.itemId] ?? item.repeatCount) <= 0).length;
            final ratio = completedCount / items.length;
            final streak = _streak(items, progressRows);
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.local_fire_department_outlined, color: theme.colorScheme.secondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'استمرارك في الذكر',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Text('$streak يوم متتالٍ', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'أتممت $completedCount من ${items.length} من أذكار الصباح والمساء اليوم',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 9),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 9,
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      ratio >= 1 ? 'اكتمل ورد الأذكار اليوم، تقبّل الله منك 🌿' : 'كل ذكر تنجزه يقرّبك من إتمام وردك اليومي',
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
