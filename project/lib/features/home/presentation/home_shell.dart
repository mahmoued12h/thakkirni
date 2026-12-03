// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../quran/presentation/quran_screen.dart';
import '../../calendar/presentation/hijri_calendar_screen.dart';
import '../../qiyam/presentation/qiyam_screen.dart';
import '../../../core/widgets/thakkirni_logo.dart';
import 'home_screen.dart';
import '../../search/presentation/search_screen.dart';
import 'settings_screen.dart';
import '../../../core/theme/backdrop.dart';
import '../../../core/profile/profile_controller.dart';
import 'welcome_checkin.dart';
import '../../../core/database/database_provider.dart';
import '../../widget/home_widget_sync.dart';
import 'more_page.dart';
import 'onboarding.dart';
import 'tab_pages.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

/// Page indexes inside the shell: 0 home, 1 Quran, 2 prayer, 3 athkar and
/// tasbih, 4 more, 5 settings, 6 search. The first five are the bottom tabs.
class _HomeShellState extends ConsumerState<HomeShell> {
  int index = 0;
  final ValueNotifier<int> _prayerSegment = ValueNotifier<int>(0);
  final ValueNotifier<int> _athkarSegment = ValueNotifier<int>(0);
  // Pages are built the first time they are opened, then kept alive.
  final Set<int> _visited = {0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      unawaited(_syncWidget());
      if (!mounted) return;
      await maybeShowOnboarding(context, onGoToTab: _goToTab);
      if (!mounted) return;
      unawaited(maybeShowWelcomeCheckin(context, name: ref.read(profileNameProvider)));
    });
  }

  @override
  void dispose() {
    _prayerSegment.dispose();
    _athkarSegment.dispose();
    super.dispose();
  }

  Future<void> _syncWidget() async {
    for (var attempt = 0; attempt < 3; attempt++) {
      if (!mounted) return;
      final stored = await syncHomeWidgetContent(ref.read(appDatabaseProvider));
      if (stored > 0) return;
      await Future<void>.delayed(const Duration(seconds: 6));
    }
  }

  void _goToTab(int tab) => setState(() => index = tab);

  /// The home screen still uses its old destination numbers; map them to the
  /// new tabs here.
  void _legacyNavigate(int value) {
    switch (value) {
      case 0:
        _goToTab(0);
      case 1:
        _athkarSegment.value = 1;
        _goToTab(3);
      case 2:
        _goToTab(1);
      case 3:
        _athkarSegment.value = 0;
        _goToTab(3);
      case 4:
        _prayerSegment.value = 0;
        _goToTab(2);
      case 5:
        _prayerSegment.value = 1;
        _goToTab(2);
      case 6:
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => Scaffold(appBar: AppBar(title: const Text('التقويم الهجري')), body: const HijriCalendarScreen()),
        ));
      case 7:
        _goToTab(5);
      case 8:
        _goToTab(6);
      case 9:
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => Scaffold(appBar: AppBar(title: const Text('قيام الليل')), body: const QiyamScreen()),
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    _visited.add(index);
    final pages = <Widget>[
      HomeScreen(onNavigate: _legacyNavigate),
      const QuranScreen(),
      PrayerTab(selected: _prayerSegment),
      AthkarTasbihTab(selected: _athkarSegment, active: index == 3),
      MorePage(onOpenSettings: () => _goToTab(5), onGoToTab: _goToTab),
      const SettingsScreen(),
      const SearchScreen(),
    ];
    final labels = [s.home, s.quran, appText(context, 'الصلاة', 'Prayer'), appText(context, 'أذكار وتسبيح', 'Adhkar & tasbih'), appText(context, 'المزيد', 'More')];
    const icons = [Icons.home_rounded, Icons.menu_book_rounded, Icons.mosque_rounded, Icons.wb_twilight_rounded, Icons.apps_rounded];
    final selectedTab = index < 5 ? index : 4;

    return Scaffold(
      body: Stack(children: [const Positioned.fill(child: AppBackdrop()), SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 8, 8, 6), child: Row(children: [
          const ThakkirniLogo(size: 38),
          const SizedBox(width: 8),
          Expanded(child: Text('ذَكِّرْنِي', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.1))),
          IconButton(tooltip: appText(context, 'البحث', 'Search'), onPressed: () => _goToTab(6), icon: const Icon(Icons.search_rounded)),
          IconButton(tooltip: appText(context, 'الإعدادات', 'Settings'), onPressed: () => _goToTab(5), icon: const Icon(Icons.tune_rounded)),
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
            onDestinationSelected: _goToTab,
            destinations: List.generate(labels.length, (i) => NavigationDestination(icon: Icon(icons[i]), label: labels[i])),
          ),
        ),
      ),
    );
  }
}
