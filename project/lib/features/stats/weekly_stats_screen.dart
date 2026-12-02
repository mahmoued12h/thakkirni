// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/database_provider.dart';
import '../../core/localization/app_strings.dart';
import '../../core/localization/digits.dart';
import '../../core/theme/app_palettes.dart';
import 'weekly_stats_logic.dart';

/// Reads what the app already records on this device. Nothing leaves the phone.
Future<Map<String, DayActivity>> loadActivity(WidgetRef ref, {int days = 90}) async {
  final db = ref.read(appDatabaseProvider);
  final now = DateTime.now();
  final from = statsDayKey(DateTime(now.year, now.month, now.day - days));
  final tasbih = <String, int>{};
  final athkar = <String, int>{};
  final pages = <String, int>{};
  final qiyam = <String, int>{};
  final habits = <String, int>{};

  for (final r in await (db.select(db.tasbihLogs)..where((t) => t.dateKey.isBiggerOrEqualValue(from))).get()) {
    tasbih[r.dateKey] = (tasbih[r.dateKey] ?? 0) + r.count;
  }
  for (final r in await (db.select(db.athkarProgress)..where((t) => t.dateKey.isBiggerOrEqualValue(from))).get()) {
    if (r.remaining <= 0) athkar[r.dateKey] = (athkar[r.dateKey] ?? 0) + 1;
  }
  for (final r in await (db.select(db.quranDailyLogs)..where((t) => t.dateKey.isBiggerOrEqualValue(from))).get()) {
    final p = r.pagesRead > 0 ? r.pagesRead : (r.readingSessions > 0 ? 1 : 0);
    pages[r.dateKey] = (pages[r.dateKey] ?? 0) + p;
  }
  for (final r in await (db.select(db.nightPrayerLogs)..where((t) => t.dateKey.isBiggerOrEqualValue(from))).get()) {
    qiyam[r.dateKey] = (qiyam[r.dateKey] ?? 0) + r.qiyamRakaat + r.witrRakaat;
  }
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('habits_v1');
    if (raw != null) {
      for (final item in jsonDecode(raw) as List) {
        for (final d in ((item as Map)['done'] as List? ?? const [])) {
          habits[d as String] = (habits[d] ?? 0) + 1;
        }
      }
    }
  } catch (_) {}

  final keys = <String>{...tasbih.keys, ...athkar.keys, ...pages.keys, ...qiyam.keys, ...habits.keys};
  return {
    for (final k in keys)
      k: DayActivity(
        tasbih: tasbih[k] ?? 0,
        athkar: athkar[k] ?? 0,
        quranPages: pages[k] ?? 0,
        qiyamRakaat: qiyam[k] ?? 0,
        habits: habits[k] ?? 0,
      ),
  };
}

class WeeklyStatsScreen extends ConsumerStatefulWidget {
  const WeeklyStatsScreen({super.key});

  @override
  ConsumerState<WeeklyStatsScreen> createState() => _WeeklyStatsScreenState();
}

class _WeeklyStatsScreenState extends ConsumerState<WeeklyStatsScreen> {
  late Future<WeeklyStats> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<WeeklyStats> _load() async => computeWeeklyStats(await loadActivity(ref), DateTime.now());

  String _n(int v) => localizeDigits(v.toString(), arabicLocale: Localizations.localeOf(context).languageCode == 'ar');

  static const _dayNames = ['س', 'ح', 'ن', 'ث', 'ر', 'خ', 'ج'];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'إحصائياتي الأسبوعية', 'My weekly stats'))),
      body: FutureBuilder<WeeklyStats>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          final s = snap.data;
          if (s == null) {
            return Center(child: Text(appText(context, 'تعذّر تحميل الإحصائيات', 'Could not load the stats')));
          }
          final any = s.dayActive.any((e) => e);
          return RefreshIndicator(
            onRefresh: () async {
              final f = _load();
              setState(() => _future = f);
              await f;
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
              children: [
                _hero(context, s, any),
                const SizedBox(height: 16),
                _days(context, s),
                const SizedBox(height: 16),
                Text(appText(context, 'هذا الأسبوع مقارنة بالأسبوع الماضي', 'This week vs last week'),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                _area(context, Icons.fingerprint_rounded, appText(context, 'التسبيح', 'Tasbih'), s.thisWeek.tasbih, s.lastWeekSamePeriod.tasbih),
                _area(context, Icons.wb_twilight_rounded, appText(context, 'أذكار مكتملة', 'Adhkar completed'), s.thisWeek.athkar, s.lastWeekSamePeriod.athkar),
                _area(context, Icons.menu_book_rounded, appText(context, 'صفحات القرآن', 'Quran pages'), s.thisWeek.quranPages, s.lastWeekSamePeriod.quranPages),
                _area(context, Icons.nightlight_round, appText(context, 'أيام قيام الليل', 'Qiyam days'), s.thisWeek.qiyamDays, s.lastWeekSamePeriod.qiyamDays),
                _area(context, Icons.checklist_rounded, appText(context, 'عاداتي (مرات الإنجاز)', 'Habits done'), s.thisWeek.habitChecks, s.lastWeekSamePeriod.habitChecks),
                const SizedBox(height: 12),
                Text(
                  appText(context, 'المقارنة بنفس عدد أيام الأسبوع الماضي. كل البيانات على هاتفك فقط. هذا مقياس للاستمرارية وليس تقييمًا دينيًا.',
                      'Compared with the same days of last week. All data stays on your phone. This measures consistency, not religious standing.'),
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _hero(BuildContext context, WeeklyStats s, bool any) {
    final pal = context.pal;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [pal.heroA, pal.heroB]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(children: [
        Row(children: [
          SizedBox(
            width: 92,
            height: 92,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox(
                width: 92,
                height: 92,
                child: CircularProgressIndicator(
                  value: s.score / 100,
                  strokeWidth: 9,
                  color: pal.onHero,
                  backgroundColor: pal.onHeroFaint,
                ),
              ),
              Text(_n(s.score), style: TextStyle(color: pal.onHero, fontSize: 30, fontWeight: FontWeight.bold)),
            ]),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(appText(context, 'اتساقك هذا الأسبوع', 'Your consistency this week'), style: TextStyle(color: pal.onHeroMuted)),
              const SizedBox(height: 4),
              Text(consistencyLabelAr(s.score, s.elapsedDays), style: TextStyle(color: pal.onHero, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                appText(context, 'متتالية الآن: ${_n(s.streak)} يوم · الأفضل: ${_n(s.bestStreak)}', 'Streak now: ${_n(s.streak)} days · best: ${_n(s.bestStreak)}'),
                style: TextStyle(color: pal.onHero),
              ),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Text(motivationAr(s.score, s.streak, s.elapsedDays, any), textAlign: TextAlign.center, style: TextStyle(color: pal.onHero, height: 1.5)),
      ]),
    );
  }

  Widget _days(BuildContext context, WeeklyStats s) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var i = 0; i < 7; i++)
          Column(children: [
            Text(_dayNames[i], style: TextStyle(color: colors.onSurfaceVariant)),
            const SizedBox(height: 6),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: s.dayActive[i] ? colors.primary : Colors.transparent,
                border: Border.all(color: i < s.elapsedDays ? colors.primary : colors.outlineVariant, width: 1.5),
              ),
              child: s.dayActive[i] ? Icon(Icons.check_rounded, size: 20, color: colors.onPrimary) : null,
            ),
          ]),
      ],
    );
  }

  Widget _area(BuildContext context, IconData icon, String title, int now, int before) {
    final colors = Theme.of(context).colorScheme;
    final up = now > before;
    final same = now == before;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: colors.primary),
        title: Text(title),
        subtitle: Text(appText(context, 'الأسبوع الماضي: ${_n(before)}', 'Last week: ${_n(before)}')),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_n(now), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(width: 6),
          Icon(same ? Icons.remove_rounded : (up ? Icons.trending_up_rounded : Icons.trending_down_rounded),
              color: same ? colors.outline : (up ? Colors.green : colors.error)),
        ]),
      ),
    );
  }
}
