from pathlib import Path
root=Path("project")
db=root/"lib/core/database/app_database.dart"
s=db.read_text()
if "class NightPrayerLogs extends Table" not in s:
 s=s.replace("class AppSettings extends Table {","""
class NightPrayerLogs extends Table {
 IntColumn get id => integer().autoIncrement()();
 TextColumn get dateKey => text()();
 IntColumn get qiyamRakaat => integer().withDefault(const Constant(0))();
 IntColumn get witrRakaat => integer().withDefault(const Constant(0))();
 DateTimeColumn get updatedAt => dateTime()();
 @override List<Set<Column>> get uniqueKeys => [{dateKey}];
}
class QuranDailyLogs extends Table {
 IntColumn get id => integer().autoIncrement()();
 TextColumn get dateKey => text()();
 IntColumn get readingSessions => integer().withDefault(const Constant(0))();
 IntColumn get pagesRead => integer().withDefault(const Constant(0))();
 IntColumn get khatmahCompletions => integer().withDefault(const Constant(0))();
 DateTimeColumn get updatedAt => dateTime()();
 @override List<Set<Column>> get uniqueKeys => [{dateKey}];
}
class AppSettings extends Table {""",1)
 s=s.replace("CustomDhikrPhrases, TasbihSessionStates])","CustomDhikrPhrases, TasbihSessionStates, NightPrayerLogs, QuranDailyLogs])",1)
 s=s.replace("int get schemaVersion => 9;","int get schemaVersion => 10;",1)
 s=s.replace("      if (from < 9) {\n        await m.createTable(tasbihSessionStates);\n      }","      if (from < 9) {\n        await m.createTable(tasbihSessionStates);\n      }\n      if (from < 10) {\n        await m.createTable(nightPrayerLogs);\n        await m.createTable(quranDailyLogs);\n      }",1)
 db.write_text(s)
d=root/"lib/features/reports/presentation"; d.mkdir(parents=True,exist_ok=True)
(d/"worship_reports_screen.dart").write_text(r'''import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';

final worshipReportProvider=FutureProvider.family<Map<String,dynamic>,bool>((ref,monthly) async {
 final db=ref.watch(appDatabaseProvider), n=DateTime.now();
 final start=monthly?DateTime(n.year,n.month,1):DateTime(n.year,n.month,n.day).subtract(Duration(days:n.weekday-1));
 final end=DateTime(n.year,n.month,n.day).add(const Duration(days:1));
 String k(DateTime x)=>'\u0024{x.year.toString().padLeft(4,'0')}-\u0024{x.month.toString().padLeft(2,'0')}-\u0024{x.day.toString().padLeft(2,'0')}';
 final a=k(start),b=k(end);
 final t=await (db.select(db.tasbihLogs)..where((x)=>x.dateKey.isBiggerOrEqualValue(a)&x.dateKey.isSmallerThanValue(b))).get();
 final q=await (db.select(db.quranDailyLogs)..where((x)=>x.dateKey.isBiggerOrEqualValue(a)&x.dateKey.isSmallerThanValue(b))).get();
 final nlogs=await (db.select(db.nightPrayerLogs)..where((x)=>x.dateKey.isBiggerOrEqualValue(a)&x.dateKey.isSmallerThanValue(b))).get();
 final kinds=<String,int>{}; for(final x in t){kinds[x.phraseText]=(kinds[x.phraseText]??0)+x.count;}
 return {'tasbih':t.fold<int>(0,(v,x)=>v+x.count),'kinds':kinds,'sessions':q.fold<int>(0,(v,x)=>v+x.readingSessions),'pages':q.fold<int>(0,(v,x)=>v+x.pagesRead),'khatmat':q.fold<int>(0,(v,x)=>v+x.khatmahCompletions),'qiyam':nlogs.fold<int>(0,(v,x)=>v+x.qiyamRakaat),'witr':nlogs.fold<int>(0,(v,x)=>v+x.witrRakaat)};
});
class WorshipReportsScreen extends ConsumerStatefulWidget {
 const WorshipReportsScreen({super.key});
 @override ConsumerState<WorshipReportsScreen> createState()=>_WorshipReportsScreenState();
}
class _WorshipReportsScreenState extends ConsumerState<WorshipReportsScreen>{
 bool monthly=false;
 String key(DateTime x)=>'\u0024{x.year.toString().padLeft(4,'0')}-\u0024{x.month.toString().padLeft(2,'0')}-\u0024{x.day.toString().padLeft(2,'0')}';
 Future<void> recordNight() async {
  final db=ref.read(appDatabaseProvider), k=key(DateTime.now());
  final old=await (db.select(db.nightPrayerLogs)..where((x)=>x.dateKey.equals(k))).getSingleOrNull();
  final q=TextEditingController(text:'\u0024{old?.qiyamRakaat??0}'),w=TextEditingController(text:'\u0024{old?.witrRakaat??0}');
  final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('تسجيل قيام الليل والوتر'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:q,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'عدد ركعات القيام')),TextField(controller:w,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'عدد ركعات الوتر'))]),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('إلغاء')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('حفظ'))]));
  if(ok==true){final a=int.tryParse(q.text),b=int.tryParse(w.text);if(a!=null&&b!=null&&a>=0&&b>=0&&a<=200&&b<=20){await db.into(db.nightPrayerLogs).insertOnConflictUpdate(NightPrayerLogsCompanion.insert(dateKey:k,qiyamRakaat:drift.Value(a),witrRakaat:drift.Value(b),updatedAt:DateTime.now()));ref.invalidate(worshipReportProvider);}}
  q.dispose();w.dispose();
 }
 Future<void> recordKhatmah() async {
  final db=ref.read(appDatabaseProvider),k=key(DateTime.now());
  final old=await (db.select(db.quranDailyLogs)..where((x)=>x.dateKey.equals(k))).getSingleOrNull();
  await db.into(db.quranDailyLogs).insertOnConflictUpdate(QuranDailyLogsCompanion.insert(dateKey:k,readingSessions:drift.Value(old?.readingSessions??0),pagesRead:drift.Value(old?.pagesRead??0),khatmahCompletions:drift.Value((old?.khatmahCompletions??0)+1),updatedAt:DateTime.now()));
  ref.invalidate(worshipReportProvider);
 }
 @override Widget build(BuildContext context){
  final r=ref.watch(worshipReportProvider(monthly));
  return Scaffold(appBar:AppBar(title:const Text('تقاريري وإنجازاتي')),body:ListView(padding:const EdgeInsets.all(16),children:[
   SegmentedButton<bool>(segments:const [ButtonSegment(value:false,label:Text('أسبوعي')),ButtonSegment(value:true,label:Text('شهري'))],selected:{monthly},onSelectionChanged:(v)=>setState(()=>monthly=v.first)),
   Card(child:ListTile(title:const Text('تسجيل قيام الليل والوتر'),subtitle:const Text('سجّل الركعات التي أديتها'),trailing:const Icon(Icons.edit),onTap:recordNight)),
   Card(child:ListTile(title:const Text('تسجيل ختمة مكتملة'),subtitle:const Text('بعد إتمام المصحف كاملًا'),trailing:const Icon(Icons.add),onTap:recordKhatmah)),
   r.when(loading:()=>const Center(child:CircularProgressIndicator()),error:(e,_)=>Text('تعذر تحميل التقرير: \u0024e'),data:(m)=>Column(children:[
    metric('إجمالي التسبيحات',m['tasbih']),Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('أنواع الذكر'),...(m['kinds'] as Map<String,int>).entries.map((e)=>ListTile(title:Text(e.key),trailing:Text('\u0024{e.value}')))]))),
    metric('جلسات قراءة القرآن',m['sessions']),metric('الصفحات التي تمت زيارتها',m['pages']),metric('الختمات المسجلة',m['khatmat']),metric('ركعات قيام الليل',m['qiyam']),metric('ركعات الوتر',m['witr']),
    const Padding(padding:EdgeInsets.all(12),child:Text('الأرقام مبنية على سجلاتك الفعلية. عدم وجود سجل لا يعني بالضرورة عدم أداء العبادة.',textAlign:TextAlign.center))
   ]))
  ]));
 }
 Widget metric(String label,int value)=>Card(child:ListTile(title:Text(label),trailing:Text('\u0024value',style:Theme.of(context).textTheme.titleLarge)));
}
''',encoding="utf-8")
home=root/"lib/features/home/presentation/home_screen.dart"; h=home.read_text()
if "التقارير والإنجازات" not in h:
 h=h.replace("_ShortcutCard(icon: Icons.access_time_rounded, title: appText(context, 'مواقيت الصلاة', 'Prayer times'), subtitle: appText(context, 'مواقيت وتنبيهات الصلاة', 'Prayer times and alerts'), onTap: () => onNavigate(4)),","_ShortcutCard(icon: Icons.access_time_rounded, title: appText(context, 'مواقيت الصلاة', 'Prayer times'), subtitle: appText(context, 'مواقيت وتنبيهات الصلاة', 'Prayer times and alerts'), onTap: () => onNavigate(4)),\n            _ShortcutCard(icon: Icons.insights_rounded, title: appText(context, 'التقارير والإنجازات', 'Reports & progress'), subtitle: appText(context, 'ملخص عباداتك أسبوعيًا وشهريًا', 'Weekly and monthly worship summary'), onTap: () => onNavigate(8)),",1);home.write_text(h)
shell=root/"lib/features/home/presentation/home_shell.dart"
s=shell.read_text()
report_import = "import '../../reports/presentation/worship_reports_screen.dart';"
if report_import not in s:
 s=s.replace("import 'settings_screen.dart';", "import 'settings_screen.dart';\\n"+report_import, 1)
if "const WorshipReportsScreen()" not in s:
 s=s.replace("const QiyamScreen()]", "const QiyamScreen(), const WorshipReportsScreen()]", 1)
shell.write_text(s)
home=root/"lib/features/home/presentation/home_screen.dart"
s=home.read_text()
s=s.replace("onTap: () => onNavigate(8)),", "onTap: () => onNavigate(10)),")
home.write_text(s)
q=root/"lib/features/quran/presentation/quran_screen.dart"; s=q.read_text()
if "recordQuranSession" not in s:
 s="import 'package:drift/drift.dart' as drift;\nimport '../../../core/database/app_database.dart';\n"+s
 s=s.replace("    super.initState();\n    WidgetsBinding.instance.addPostFrameCallback((_) async {\n      final service = ref.read(quranTafsirServiceProvider);","    super.initState();\n    WidgetsBinding.instance.addPostFrameCallback((_) async {\n      final service = ref.read(quranTafsirServiceProvider);",1)
 method="""
  Future<void> _recordQuranSession() async {
    final db=ref.read(quranRepositoryProvider).db,n=DateTime.now();
    final k='\u0024{n.year.toString().padLeft(4,'0')}-\u0024{n.month.toString().padLeft(2,'0')}-\u0024{n.day.toString().padLeft(2,'0')}';
    final old=await (db.select(db.quranDailyLogs)..where((x)=>x.dateKey.equals(k))).getSingleOrNull();
    await db.into(db.quranDailyLogs).insertOnConflictUpdate(QuranDailyLogsCompanion.insert(dateKey:k,readingSessions:drift.Value((old?.readingSessions??0)+1),pagesRead:drift.Value(old?.pagesRead??0),khatmahCompletions:drift.Value(old?.khatmahCompletions??0),updatedAt:DateTime.now()));
  }
  Future<void> _recordQuranPage() async {
    final db=ref.read(quranRepositoryProvider).db,n=DateTime.now();
    final k='\u0024{n.year.toString().padLeft(4,'0')}-\u0024{n.month.toString().padLeft(2,'0')}-\u0024{n.day.toString().padLeft(2,'0')}';
    final old=await (db.select(db.quranDailyLogs)..where((x)=>x.dateKey.equals(k))).getSingleOrNull();
    await db.into(db.quranDailyLogs).insertOnConflictUpdate(QuranDailyLogsCompanion.insert(dateKey:k,readingSessions:drift.Value(old?.readingSessions??0),pagesRead:drift.Value((old?.pagesRead??0)+1),khatmahCompletions:drift.Value(old?.khatmahCompletions??0),updatedAt:DateTime.now()));
  }
"""
 s=s.replace("  Future<void> _showTafsir(",method+"\n  Future<void> _showTafsir(",1)
 s=s.replace("                setState(() => _currentPage = page);\n                final ayahs = await repository.getPageAyahs(page);","                setState(() => _currentPage = page);\n                await _recordQuranPage();\n                final ayahs = await repository.getPageAyahs(page);",1);q.write_text(s)
print("Worship tracking integration applied")
