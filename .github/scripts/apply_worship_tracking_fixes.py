from pathlib import Path
root=Path("project")
db=root/"lib/core/database/app_database.dart"
s=db.read_text(encoding="utf-8")
if "if (from < 10)" not in s:
 s=s.replace("      if (from < 9) {\n        await m.createTable(tasbihSessionStates);\n      }","      if (from < 9) {\n        await m.createTable(tasbihSessionStates);\n      }\n      if (from < 10) {\n        await m.createTable(nightPrayerLogs);\n        await m.createTable(quranDailyLogs);\n      }",1)
db.write_text(s,encoding="utf-8")
d=root/"lib/features/reports/presentation"
d.mkdir(parents=True,exist_ok=True)
source=r'''import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

String _dateKey(DateTime value) => value.toIso8601String().substring(0, 10);

final worshipReportProvider = FutureProvider.family<Map<String, dynamic>, bool>((ref, monthly) async {
  final db = ref.watch(appDatabaseProvider);
  final now = DateTime.now();
  final start = monthly ? DateTime(now.year, now.month, 1) : DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
  final end = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
  final from = _dateKey(start), until = _dateKey(end);
  final tasbih = await (db.select(db.tasbihLogs)..where((r) => r.dateKey.isBiggerOrEqualValue(from) & r.dateKey.isSmallerThanValue(until))).get();
  final quran = await (db.select(db.quranDailyLogs)..where((r) => r.dateKey.isBiggerOrEqualValue(from) & r.dateKey.isSmallerThanValue(until))).get();
  final night = await (db.select(db.nightPrayerLogs)..where((r) => r.dateKey.isBiggerOrEqualValue(from) & r.dateKey.isSmallerThanValue(until))).get();
  final kinds = <String, int>{};
  for (final row in tasbih) { kinds[row.phraseText] = (kinds[row.phraseText] ?? 0) + row.count; }
  return {
    'tasbih': tasbih.fold<int>(0, (sum, row) => sum + row.count),
    'kinds': kinds,
    'sessions': quran.fold<int>(0, (sum, row) => sum + row.readingSessions),
    'pages': quran.fold<int>(0, (sum, row) => sum + row.pagesRead),
    'khatmat': quran.fold<int>(0, (sum, row) => sum + row.khatmahCompletions),
    'qiyam': night.fold<int>(0, (sum, row) => sum + row.qiyamRakaat),
    'witr': night.fold<int>(0, (sum, row) => sum + row.witrRakaat),
  };
});

class WorshipReportsScreen extends ConsumerStatefulWidget {
  const WorshipReportsScreen({super.key});
  @override ConsumerState<WorshipReportsScreen> createState() => _WorshipReportsScreenState();
}
class _WorshipReportsScreenState extends ConsumerState<WorshipReportsScreen> {
  bool monthly = false;
  Future<void> _recordNight() async {
    final db = ref.read(appDatabaseProvider);
    final key = _dateKey(DateTime.now());
    final old = await (db.select(db.nightPrayerLogs)..where((r) => r.dateKey.equals(key))).getSingleOrNull();
    if (!mounted) return;
    final q = TextEditingController(text: (old?.qiyamRakaat ?? 0).toString());
    final w = TextEditingController(text: (old?.witrRakaat ?? 0).toString());
    final saved = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('تسجيل قيام الليل والوتر'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: q, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ركعات قيام الليل')),
        TextField(controller: w, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ركعات الوتر')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حفظ')),
      ],
    ));
    final qValue = int.tryParse(q.text), wValue = int.tryParse(w.text);
    q.dispose(); w.dispose();
    if (saved != true || !mounted) return;
    if (qValue == null || wValue == null || qValue < 0 || wValue < 0 || qValue > 200 || wValue > 20) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('أدخل أعدادًا صحيحة وصالحة.')));
      return;
    }
    await db.into(db.nightPrayerLogs).insertOnConflictUpdate(NightPrayerLogsCompanion.insert(
      dateKey: key, qiyamRakaat: drift.Value(qValue), witrRakaat: drift.Value(wValue), updatedAt: DateTime.now(),
    ));
    ref.invalidate(worshipReportProvider);
  }
  Future<void> _recordKhatmah() async {
    final db = ref.read(appDatabaseProvider);
    final key = _dateKey(DateTime.now());
    final old = await (db.select(db.quranDailyLogs)..where((r) => r.dateKey.equals(key))).getSingleOrNull();
    await db.into(db.quranDailyLogs).insertOnConflictUpdate(QuranDailyLogsCompanion.insert(
      dateKey: key, readingSessions: drift.Value(old?.readingSessions ?? 0), pagesRead: drift.Value(old?.pagesRead ?? 0),
      khatmahCompletions: drift.Value((old?.khatmahCompletions ?? 0) + 1), updatedAt: DateTime.now(),
    ));
    ref.invalidate(worshipReportProvider);
  }
  @override Widget build(BuildContext context) {
    final report = ref.watch(worshipReportProvider(monthly));
    return Scaffold(appBar: AppBar(title: const Text('تقاريري وإنجازاتي')), body: ListView(padding: const EdgeInsets.all(16), children: [
      SegmentedButton<bool>(segments: const [ButtonSegment(value: false, label: Text('أسبوعي')), ButtonSegment(value: true, label: Text('شهري'))],
        selected: {monthly}, onSelectionChanged: (v) => setState(() => monthly = v.first)),
      Card(child: ListTile(title: const Text('تسجيل قيام الليل والوتر'), subtitle: const Text('سجّل الركعات التي أديتها بالفعل'), trailing: const Icon(Icons.edit), onTap: _recordNight)),
      Card(child: ListTile(title: const Text('تسجيل ختمة مكتملة'), subtitle: const Text('بعد إتمام المصحف كاملًا'), trailing: const Icon(Icons.add), onTap: _recordKhatmah)),
      report.when(loading: () => const Center(child: CircularProgressIndicator()), error: (e, _) => Text('تعذر تحميل التقرير: ' + e.toString()),
        data: (m) => Column(children: [
          _metric('إجمالي التسبيحات', m['tasbih'] as int),
          Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('تفصيل الأذكار', style: TextStyle(fontWeight: FontWeight.bold)),
            if ((m['kinds'] as Map<String, int>).isEmpty) const Text('لا توجد تسبيحات مسجلة في هذه الفترة.')
            else ...(m['kinds'] as Map<String, int>).entries.map((e) => ListTile(title: Text(e.key), trailing: Text(e.value.toString()))),
          ]))),
          _metric('جلسات قراءة القرآن', m['sessions'] as int), _metric('الصفحات التي تمت زيارتها', m['pages'] as int),
          _metric('الختمات المسجلة', m['khatmat'] as int), _metric('ركعات قيام الليل', m['qiyam'] as int), _metric('ركعات الوتر', m['witr'] as int),
          const Padding(padding: EdgeInsets.all(12), child: Text('الأرقام مبنية على السجلات المتاحة. غياب السجل لا يعني بالضرورة عدم أداء العبادة.', textAlign: TextAlign.center)),
        ])),
    ]));
  }
  Widget _metric(String label, int value) => Card(child: ListTile(title: Text(label), trailing: Text(value.toString(), style: Theme.of(context).textTheme.titleLarge)));
}
'''
(d/"worship_reports_screen.dart").write_text(source,encoding="utf-8")
shell=root/"lib/features/home/presentation/home_shell.dart"
s=shell.read_text()
if "WorshipReportsScreen" not in s:
 s=s.replace("import 'settings_screen.dart';","import 'settings_screen.dart';\nimport '../../reports/presentation/worship_reports_screen.dart';",1)
 s=s.replace("const HijriCalendarScreen(), const SettingsScreen()];","const HijriCalendarScreen(), const SettingsScreen(), const WorshipReportsScreen()];",1)
shell.write_text(s)
home=root/"lib/features/home/presentation/home_screen.dart"
s=home.read_text()
if "التقارير والإنجازات" not in s:
 s=s.replace("_ShortcutCard(icon: Icons.access_time_rounded, title: appText(context, 'مواقيت الصلاة', 'Prayer times'), subtitle: appText(context, 'مواقيت وتنبيهات الصلاة', 'Prayer times and alerts'), onTap: () => onNavigate(4)),","_ShortcutCard(icon: Icons.access_time_rounded, title: appText(context, 'مواقيت الصلاة', 'Prayer times'), subtitle: appText(context, 'مواقيت وتنبيهات الصلاة', 'Prayer times and alerts'), onTap: () => onNavigate(4)),\n            _ShortcutCard(icon: Icons.insights_rounded, title: appText(context, 'التقارير والإنجازات', 'Reports & progress'), subtitle: appText(context, 'ملخص عباداتك أسبوعيًا وشهريًا', 'Weekly and monthly worship summary'), onTap: () => onNavigate(8)),",1)
home.write_text(s)
quran=root/"lib/features/quran/presentation/quran_screen.dart"
s=quran.read_text()
if "_recordQuranSession" not in s:
 s="import 'package:drift/drift.dart' as drift;\n"+s
 methods=r'''
  String _quranLogDateKey() => DateTime.now().toIso8601String().substring(0, 10);
  Future<void> _recordQuranSession() async {
    final db = ref.read(quranRepositoryProvider).db;
    final key = _quranLogDateKey();
    final old = await (db.select(db.quranDailyLogs)..where((r) => r.dateKey.equals(key))).getSingleOrNull();
    await db.into(db.quranDailyLogs).insertOnConflictUpdate(QuranDailyLogsCompanion.insert(
      dateKey: key, readingSessions: drift.Value((old?.readingSessions ?? 0) + 1),
      pagesRead: drift.Value(old?.pagesRead ?? 0), khatmahCompletions: drift.Value(old?.khatmahCompletions ?? 0), updatedAt: DateTime.now(),
    ));
  }
  Future<void> _recordQuranPage() async {
    final db = ref.read(quranRepositoryProvider).db;
    final key = _quranLogDateKey();
    final old = await (db.select(db.quranDailyLogs)..where((r) => r.dateKey.equals(key))).getSingleOrNull();
    await db.into(db.quranDailyLogs).insertOnConflictUpdate(QuranDailyLogsCompanion.insert(
      dateKey: key, readingSessions: drift.Value(old?.readingSessions ?? 0),
      pagesRead: drift.Value((old?.pagesRead ?? 0) + 1), khatmahCompletions: drift.Value(old?.khatmahCompletions ?? 0), updatedAt: DateTime.now(),
    ));
  }
'''
 s=s.replace("  Future<void> _showTafsir(",methods+"\n  Future<void> _showTafsir(",1)
 needle="final ayah = await ref.read(quranRepositoryProvider).getAyahByVerseKey(widget.initialVerseKey);"
 # Session logging is attached after duplicate initState blocks are merged.
 s=s.replace("setState(() => _currentPage = page);\n                final ayahs = await repository.getPageAyahs(page);","setState(() => _currentPage = page);\n                await _recordQuranPage();\n                final ayahs = await repository.getPageAyahs(page);",1)
 quran.write_text(s)

# The session writer is inserted into the reader's own initState callback.
# Scope the anchor to initState: the same provider read is also used by the
# tafsir dialog later in this class, so searching the whole class is ambiguous.
s = quran.read_text(encoding="utf-8")
reader_marker = "class _QuranReaderScreenState extends ConsumerState<QuranReaderScreen> {"
if reader_marker not in s:
    raise SystemExit("Quran reader state was not found; refusing session-log insertion.")
reader_start = s.index(reader_marker)
init_marker = "  void initState() {"
init_start = s.find(init_marker, reader_start)
if init_start < 0:
    raise SystemExit("Quran reader initState was not found.")
next_override = s.find("\\n  @override", init_start + len(init_marker))
if next_override < 0:
    raise SystemExit("Could not determine the end of Quran reader initState.")
init_block = s[init_start:next_override]
invocation = "_recordQuranSession();"
if invocation not in init_block:
    anchor = "      final service = ref.read(quranTafsirServiceProvider);"
    if init_block.count(anchor) != 1:
        raise SystemExit("Expected one tafsir-service anchor inside Quran reader initState.")
    init_block = init_block.replace(anchor, """      try {
        await _recordQuranSession();
      } catch (_) {
        // Statistics are best-effort and must never block Quran reading.
      }
      final service = ref.read(quranTafsirServiceProvider);""", 1)
    s = s[:init_start] + init_block + s[next_override:]
    quran.write_text(s, encoding="utf-8")
elif init_block.count(invocation) != 1:
    raise SystemExit("Expected exactly one Quran session-log invocation in initState.")

print("Worship tracking fixes applied")
