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
import '../../../core/database/database_provider.dart';
import '../../widget/home_widget_sync.dart';
import '../../library/presentation/hadith_library_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_syncWidget()));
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
    final pages = [HomeScreen(onNavigate: (value) => setState(() => index = value)), TasbihScreen(isActive: index == 1), const QuranScreen(), const AthkarScreen(), const PrayersScreen(), const QiblaScreen(), const HijriCalendarScreen(), const SettingsScreen(), const SearchScreen(), const QiyamScreen()];
    const tabIndexes = [0, 1, 2, 3, 4, 5];
    final labels = [s.home, s.tasbih, s.quran, s.athkar, s.prayers, s.qibla];
    const icons = [Icons.home_rounded, Icons.fingerprint_rounded, Icons.menu_book_rounded, Icons.wb_twilight_rounded, Icons.mosque_rounded, Icons.explore_rounded];
    final selectedTab = tabIndexes.indexOf(index) < 0 ? 0 : tabIndexes.indexOf(index);

    return Scaffold(
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 8), child: Row(children: [
          const ThakkirniLogo(size: 42),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ذَكِّرْنِي', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.1)),
            Text(appText(context, 'رفيقك للذكر والطمأنينة', 'Your companion for remembrance and peace'), style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).hintColor)),
          ])),
          IconButton(tooltip: appText(context, 'التقويم الهجري', 'Hijri calendar'), onPressed: () => setState(() => index = 6), icon: const Icon(Icons.calendar_month_rounded)),
          IconButton(tooltip: appText(context, 'مكتبة الحديث', 'Hadith library'), onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HadithLibraryScreen())), icon: const Icon(Icons.local_library_rounded)),
          IconButton(tooltip: appText(context, 'البحث', 'Search'), onPressed: () => setState(() => index = 8), icon: const Icon(Icons.search_rounded)),
          IconButton(tooltip: appText(context, 'قيام الليل', 'Qiyam'), onPressed: () => setState(() => index = 9), icon: const Icon(Icons.nightlight_round)),
          IconButton(tooltip: appText(context, 'الإعدادات', 'Settings'), onPressed: () => setState(() => index = 7), icon: const Icon(Icons.tune_rounded)),
        ])),
        Expanded(child: IndexedStack(index: index, children: pages)),
      ])),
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
