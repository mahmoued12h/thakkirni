import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column;

import '../../../core/profile/profile_controller.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/thakkirni_theme.dart';
import '../../tasbih/presentation/tasbih_screen.dart';
import 'spiritual_companion_card.dart';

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
              colors: [AppColors.midEmerald, AppColors.midnight],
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
        _PrayerCard(),
        const SizedBox(height: 12),
        const SpiritualCompanionCard(),
        const SizedBox(height: 12),
        _DailyHabitCard(database: database),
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
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = dark ? const Color(0xFFF8EBC7) : AppColors.emerald;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: dark
                  ? const [Color(0xFF173F35), Color(0xFF102B25)]
                  : const [Color(0xFFFFFFFF), Color(0xFFF6F0E2)],
            ),
            border: Border.all(color: AppColors.gold.withValues(alpha: dark ? .45 : .35)),
            boxShadow: [
              BoxShadow(
                color: AppColors.emerald.withValues(alpha: dark ? .12 : .07),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFE9D28B), Color(0xFFD4AF37)],
                    ),
                    boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: .2), blurRadius: 12)],
                  ),
                  child: Icon(icon, size: 24, color: AppColors.emerald),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: foreground, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: foreground.withValues(alpha: .72))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrayerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF17614F), Color(0xFF0D3D33), Color(0xFF0B2924)],
        ),
        border: Border.all(color: AppColors.gold.withValues(alpha: .62)),
        boxShadow: [
          BoxShadow(color: AppColors.emerald.withValues(alpha: dark ? .28 : .14), blurRadius: 22, offset: const Offset(0, 9)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.gold.withValues(alpha: .2)),
              child: const Icon(Icons.mosque_rounded, color: AppColors.softGold),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(appText(context, 'موعد الصلاة القادمة', 'Next prayer'), style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 16))),
            const Icon(Icons.auto_awesome, color: AppColors.softGold, size: 20),
          ]),
          const SizedBox(height: 15),
          Text(
            appText(context, 'اضبط موقعك لحساب المواقيت بدقة', 'Set your location to calculate accurate prayer times'),
            style: const TextStyle(color: Color(0xFFFFEFC5), fontSize: 18, fontWeight: FontWeight.w700, height: 1.5),
          ),
          const SizedBox(height: 5),
          Text(
            appText(context, 'ستظهر الصلاة التالية والوقت المتبقي هنا بعد تفعيل الموقع.', 'Your next prayer and countdown will appear here after location setup.'),
            style: const TextStyle(color: Colors.white70, height: 1.6),
          ),
        ],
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
