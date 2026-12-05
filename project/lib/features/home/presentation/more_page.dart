// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';

import '../../../core/config/build_flavour.dart';

import '../../audio/audio_manager_screen.dart';
import '../../backup/backup_screen.dart';
import '../../calendar/presentation/hijri_calendar_screen.dart';
import '../../hifz/hifz_screen.dart';
import '../../library/presentation/duas_screen.dart';
import '../../library/presentation/islamic_library_screen.dart';
import '../../qiyam/presentation/qiyam_screen.dart';
import '../../ramadan/ramadan_screen.dart';
import '../../sources/presentation/sources_screen.dart';
import '../../stats/weekly_stats_screen.dart';
import '../../stories/stories_screen.dart';
import '../../zakat/zakat_screen.dart';
import '../../habits/presentation/habit_screen.dart';
import 'onboarding.dart';

Route<void> _page(Widget child) => MaterialPageRoute<void>(builder: (_) => child);

Route<void> _withBar(String title, Widget child) => MaterialPageRoute<void>(
      builder: (_) => Scaffold(appBar: AppBar(title: Text(title)), body: child),
    );

/// The "More" tab: everything that is not a main tab, grouped by purpose.
class MorePage extends StatelessWidget {
  const MorePage({super.key, required this.onOpenSettings, required this.onGoToTab});
  final VoidCallback onOpenSettings;
  final ValueChanged<int> onGoToTab;

  @override
  Widget build(BuildContext context) {
    final nav = Navigator.of(context);
    Widget item(IconData icon, String title, VoidCallback onTap, {String? subtitle}) => Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: Icon(icon),
            title: Text(title),
            subtitle: subtitle == null ? null : Text(subtitle),
            trailing: const Icon(Icons.chevron_left_rounded),
            onTap: onTap,
          ),
        );
    Widget heading(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
          child: Text(t, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Text('المزيد', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        heading('القرآن'),
        item(Icons.headphones_rounded, 'التلاوات', () => nav.push(_page(const AudioManagerScreen())), subtitle: 'اختر القارئ ونزّل السور'),
        item(Icons.psychology_alt_rounded, 'حفظ القرآن', () => nav.push(_page(const HifzScreen())), subtitle: 'تكرار وتسميع وإخفاء ومراجعة'),
        item(Icons.auto_stories_rounded, 'قصص القرآن', () => nav.push(_page(const StoriesScreen()))),
        heading('المكتبة'),
        item(Icons.local_library_rounded, 'المكتبة الإسلامية', () => nav.push(_page(const IslamicLibraryScreen())),
            subtitle: kFdroidFlavour ? 'حادي الأرواح (مقتطف: ٥ أبواب)' : 'الأربعون النووية والقدسية ورياض الصالحين وحصن المسلم'),
        if (!kFdroidFlavour)
          item(Icons.front_hand_rounded, 'الأدعية', () => nav.push(_page(const DuasScreen())), subtitle: 'حصن المسلم بالنطق والترجمة، وآيات «رَبَّنَا»'),
        heading('العبادة'),
        item(Icons.nights_stay_rounded, 'وضع رمضان', () => nav.push(_page(const RamadanScreen()))),
        item(Icons.calculate_rounded, 'حاسبة الزكاة', () => nav.push(_page(const ZakatScreen()))),
        item(Icons.nightlight_round, 'قيام الليل', () => nav.push(_withBar('قيام الليل', const QiyamScreen()))),
        item(Icons.checklist_rounded, 'متتبع العادات', () => nav.push(_page(const HabitScreen()))),
        item(Icons.calendar_month_rounded, 'التقويم الهجري', () => nav.push(_withBar('التقويم الهجري', const HijriCalendarScreen()))),
        heading('أدواتي'),
        item(Icons.insights_rounded, 'إحصائياتي الأسبوعية', () => nav.push(_page(const WeeklyStatsScreen()))),
        item(Icons.backup_rounded, 'نسخ احتياطي واستعادة', () => nav.push(_page(const BackupScreen()))),
        heading('عن التطبيق'),
        item(Icons.tune_rounded, 'الإعدادات', onOpenSettings),
        item(Icons.verified_outlined, 'المصادر والمراجع', () => nav.push(_page(const SourcesScreen()))),
        item(Icons.explore_outlined, 'جولة تعريفية بالتطبيق', () => showOnboarding(context, onGoToTab: onGoToTab)),
      ],
    );
  }
}
