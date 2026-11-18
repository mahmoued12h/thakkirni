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

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int index = 0;
  final Set<int> _visited = {0};

  void _navigateTo(int next) {
    if (next < 0 || next > 9) return;
    setState(() {
      index = next;
      _visited.add(next);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final pages = <Widget>[
      HomeScreen(onNavigate: _navigateTo),
      TasbihScreen(isActive: index == 1),
      const QuranScreen(),
      const AthkarScreen(),
      const PrayersScreen(),
      const QiblaScreen(),
      const HijriCalendarScreen(),
      const SettingsScreen(),
      const SearchScreen(),
      const QiyamScreen(),
    ];
    // Keep feature state after first visit, but do not initialize sensors,
    // location, notifications or other feature services on app launch.
    final children = List<Widget>.generate(
      pages.length,
      (i) => _visited.contains(i) ? pages[i] : const SizedBox.shrink(),
    );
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
          IconButton(tooltip: appText(context, 'البحث', 'Search'), onPressed: () => _navigateTo(8), icon: const Icon(Icons.search_rounded)),
          IconButton(tooltip: appText(context, 'قيام الليل', 'Qiyam'), onPressed: () => _navigateTo(9), icon: const Icon(Icons.nightlight_round)),
          IconButton(tooltip: appText(context, 'الإعدادات', 'Settings'), onPressed: () => _navigateTo(7), icon: const Icon(Icons.tune_rounded)),
        ])),
        Expanded(child: IndexedStack(index: index, children: children)),
      ])),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: NavigationBar(
            selectedIndex: selectedTab,
            height: 72,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (value) => _navigateTo(tabIndexes[value]),
            destinations: List.generate(labels.length, (i) => NavigationDestination(icon: Icon(icons[i]), label: labels[i])),
          ),
        ),
      ),
    );
  }
}
