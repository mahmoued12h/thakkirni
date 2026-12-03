// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import '../../backup/backup_screen.dart';
import '../../sources/presentation/sources_screen.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../tasbih/presentation/tasbih_screen.dart';
import '../../quran/presentation/quran_screen.dart';
import '../../athkar/presentation/athkar_screen.dart';
import '../../prayers/presentation/prayers_screen.dart';
import '../../qibla/presentation/qibla_screen.dart';
import '../../calendar/presentation/hijri_calendar_screen.dart';
import '../../../core/widgets/thakkirni_logo.dart';
import 'home_screen.dart';
import '../../search/presentation/search_screen.dart';
import '../../qiyam/presentation/qiyam_screen.dart';
import 'settings_screen.dart';
import '../../../core/theme/backdrop.dart';
import '../../habits/presentation/habit_screen.dart';
import '../../social/friend_reminder_screen.dart';
import '../../stories/stories_screen.dart';
import '../../stats/weekly_stats_screen.dart';
import '../../zakat/zakat_screen.dart';
import '../../audio/audio_manager_screen.dart';
import '../../library/presentation/islamic_library_screen.dart';
import '../../ramadan/ramadan_screen.dart';
import '../../../core/profile/profile_controller.dart';
import 'welcome_checkin.dart';
import '../../../core/widgets/keep_awake_scope.dart';
import '../../../core/database/database_provider.dart';
import '../../widget/home_widget_sync.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int index = 0;
  // Pages are built the first time they are opened, then kept alive. Building
  // all ten at launch slowed cold start and ran sensors and timers needlessly.
  final Set<int> _visited = {0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_syncWidget());
      unawaited(maybeShowWelcomeCheckin(context, name: ref.read(profileNameProvider)));
    });
  }

  Future<void> _syncWidget() async {
    for (var attempt = 0; attempt < 3; attempt++) {
      if (!mounted) return;
      final stored = await syncHomeWidgetContent(ref.read(appDatabaseProvider));
      if (stored > 0) return;
      await Future<void>.delayed(const Duration(seconds: 6));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    _visited.add(index);
    final pages = [HomeScreen(onNavigate: (value) => setState(() => index = value)), KeepAwakeScope(active: index == 1, child: TasbihScreen(isActive: index == 1)), const QuranScreen(), const AthkarScreen(), const PrayersScreen(), const QiblaScreen(), const HijriCalendarScreen(), const SettingsScreen(), const SearchScreen(), const QiyamScreen()];
    const tabIndexes = [0, 1, 2, 3, 4, 5];
    final labels = [s.home, s.tasbih, s.quran, s.athkar, s.prayers, s.qibla];
    const icons = [Icons.home_rounded, Icons.fingerprint_rounded, Icons.menu_book_rounded, Icons.wb_twilight_rounded, Icons.mosque_rounded, Icons.explore_rounded];
    final selectedTab = tabIndexes.indexOf(index) < 0 ? 0 : tabIndexes.indexOf(index);

    return Scaffold(
      body: Stack(children: [const Positioned.fill(child: AppBackdrop()), SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 8, 8, 6), child: Row(children: [
          const ThakkirniLogo(size: 38),
          const SizedBox(width: 8),
          Expanded(child: Text('ذَكِّرْنِي', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.1))),
          IconButton(tooltip: appText(context, 'البحث', 'Search'), onPressed: () => setState(() => index = 8), icon: const Icon(Icons.search_rounded)),
          IconButton(tooltip: appText(context, 'الإعدادات', 'Settings'), onPressed: () => setState(() => index = 7), icon: const Icon(Icons.tune_rounded)),
          PopupMenuButton<String>(
            tooltip: appText(context, 'المزيد', 'More'),
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              switch (value) {
                case 'calendar':
                  setState(() => index = 6);
                  break;
                case 'library':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const IslamicLibraryScreen()));
                  break;
                case 'sources':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SourcesScreen()));
                  break;
                case 'qiyam':
                  setState(() => index = 9);
                  break;
                case 'stats':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WeeklyStatsScreen()));
                  break;
                case 'audio':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AudioManagerScreen()));
                  break;
                case 'ramadan':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RamadanScreen()));
                  break;
                case 'backup':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BackupScreen()));
                  break;
                case 'zakat':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ZakatScreen()));
                  break;
                case 'habits':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HabitScreen()));
                  break;
                case 'friend':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FriendReminderScreen()));
                  break;
                case 'stories':
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => const StoriesScreen()));
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(value: 'calendar', child: ListTile(leading: const Icon(Icons.calendar_month_rounded), title: Text(appText(context, 'التقويم الهجري', 'Hijri calendar')))),
              PopupMenuItem(value: 'library', child: ListTile(leading: const Icon(Icons.local_library_rounded), title: Text(appText(context, 'المكتبة', 'Library')))),
              PopupMenuItem(value: 'sources', child: ListTile(leading: const Icon(Icons.verified_outlined), title: Text(appText(context, 'المصادر والمراجعات', 'Sources & review')))),
              PopupMenuItem(value: 'stats', child: ListTile(leading: const Icon(Icons.insights_rounded), title: Text(appText(context, 'إحصائياتي الأسبوعية', 'Weekly stats')))),
              PopupMenuItem(value: 'audio', child: ListTile(leading: const Icon(Icons.headphones_rounded), title: Text(appText(context, 'التلاوات', 'Recitations')))),
              PopupMenuItem(value: 'ramadan', child: ListTile(leading: const Icon(Icons.nights_stay_rounded), title: Text(appText(context, 'وضع رمضان', 'Ramadan mode')))),
              PopupMenuItem(value: 'backup', child: ListTile(leading: const Icon(Icons.backup_rounded), title: Text(appText(context, 'نسخ احتياطي واستعادة', 'Backup & restore')))),
              PopupMenuItem(value: 'zakat', child: ListTile(leading: const Icon(Icons.calculate_rounded), title: Text(appText(context, 'حاسبة الزكاة', 'Zakat calculator')))),
              PopupMenuItem(value: 'habits', child: ListTile(leading: const Icon(Icons.checklist_rounded), title: Text(appText(context, 'متتبع العادات', 'Habit tracker')))),
              PopupMenuItem(value: 'stories', child: ListTile(leading: const Icon(Icons.auto_stories_rounded), title: Text(appText(context, 'قصص القرآن', 'Stories in the Quran')))),
              PopupMenuItem(value: 'friend', child: ListTile(leading: const Icon(Icons.share_rounded), title: Text(appText(context, 'تذكير صديق', 'Remind a friend')))),
              PopupMenuItem(value: 'qiyam', child: ListTile(leading: const Icon(Icons.nightlight_round), title: Text(appText(context, 'قيام الليل', 'Qiyam')))),
            ],
          ),
        ])),
        Expanded(child: IndexedStack(index: index, children: [for (var i = 0; i < pages.length; i++) _visited.contains(i) ? pages[i] : const SizedBox.shrink()])),
      ]))]),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: NavigationBar(
            selectedIndex: selectedTab,
            height: 72,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (value) => setState(() => index = tabIndexes[value]),
            destinations: List.generate(labels.length, (i) => NavigationDestination(icon: Icon(icons[i]), label: labels[i])),
          ),
        ),
      ),
    );
  }
}
