from pathlib import Path
root=Path("project")
d=root/"lib/features/prayers/data"
d.mkdir(parents=True,exist_ok=True)
service=r'''import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../domain/prayer_schedule.dart';
import 'location_service.dart';
import 'prayer_calculation_service.dart';

enum NightPrayerReminder { thirdLast, ishaStart, beforeFajr, off }
class NightPrayerWindow {
 const NightPrayerWindow({required this.isha,required this.maghrib,required this.fajr,required this.thirdLastStart});
 final DateTime isha,maghrib,fajr,thirdLastStart;
 static NightPrayerWindow? calculate({required PrayerSchedule today,required PrayerSchedule tomorrow}) {
  final maghrib=today.events.firstWhere((e)=>e.name==PrayerName.maghrib).time;
  final isha=today.events.firstWhere((e)=>e.name==PrayerName.isha).time;
  final tomorrowFajr=tomorrow.events.firstWhere((e)=>e.name==PrayerName.fajr).time;
  final fajr=tomorrowFajr;
  final nightStart=maghrib;
  final duration=fajr.difference(nightStart);
  if(duration<=Duration.zero||isha.isAfter(fajr))return null;
  final third=fajr.subtract(Duration(milliseconds:duration.inMilliseconds~/3));
  return NightPrayerWindow(isha:isha,maghrib:nightStart,fajr:fajr,thirdLastStart:third);
 }
}
class NightPrayerNotificationService {
 static const _enabled='night_prayer_reminder_enabled',_kind='night_prayer_reminder_kind',_before='night_prayer_before_fajr_minutes',_target='night_prayer_qiyam_target',_witr='night_prayer_witr_choice';
 static const int _id=43101;
 static const int _days=3;
 final FlutterLocalNotificationsPlugin _plugin=FlutterLocalNotificationsPlugin();
 bool _initialized=false;
 Future<void> initialize() async {
  if(_initialized)return;
  tz_data.initializeTimeZones();
  try { final zone = await FlutterTimezone.getLocalTimezone(); tz.setLocalLocation(tz.getLocation(zone)); } catch (_) { tz.setLocalLocation(tz.getLocation('Africa/Cairo')); }
  const settings=InitializationSettings(android:AndroidInitializationSettings('@mipmap/ic_launcher'),iOS:DarwinInitializationSettings());
  await _plugin.initialize(settings);
  _initialized=true;
 }
 Future<bool> enabled() async=>(await SharedPreferences.getInstance()).getBool(_enabled)??false;
 Future<void> setEnabled(bool v) async { final p=await SharedPreferences.getInstance(); await p.setBool(_enabled,v); if(v){ final android=_plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>(); await android?.requestNotificationsPermission(); await android?.requestExactAlarmsPermission(); } }
 Future<NightPrayerReminder> reminderKind() async {
  final p=await SharedPreferences.getInstance();
  return NightPrayerReminder.values.firstWhere((v)=>v.name==(p.getString(_kind)??'thirdLast'),orElse:()=>NightPrayerReminder.thirdLast);
 }
 Future<void> setReminderKind(NightPrayerReminder v) async { final p=await SharedPreferences.getInstance(); await p.setString(_kind,v.name); }
 Future<int> beforeFajrMinutes() async=>(await SharedPreferences.getInstance()).getInt(_before)??30;
 Future<void> setBeforeFajrMinutes(int v) async { final p=await SharedPreferences.getInstance(); await p.setInt(_before,v.clamp(5,180).toInt()); }
 Future<int> qiyamTarget() async=>(await SharedPreferences.getInstance()).getInt(_target)??8;
 Future<void> setQiyamTarget(int v) async { final p=await SharedPreferences.getInstance(); await p.setInt(_target,v.clamp(2,40).toInt()); }
 Future<int> witrChoice() async=>(await SharedPreferences.getInstance()).getInt(_witr)??1;
 Future<void> setWitrChoice(int v) async { final p=await SharedPreferences.getInstance(); await p.setInt(_witr,v); }
 Future<void> cancel() async {await initialize();for(var i=0;i<_days;i++){await _plugin.cancel(_id+i);}}
 Future<void> rescheduleUpcoming({required DeviceCoordinates coordinates,required Madhab madhab,required PrayerCalculationService calculationService}) async {
  await initialize();await cancel();
  if(!await enabled())return;
  final kind=await reminderKind();
  if(kind==NightPrayerReminder.off)return;
  final before=await beforeFajrMinutes();
  const details=NotificationDetails(android:AndroidNotificationDetails('thakkirni_night_prayer','قيام الليل والوتر',channelDescription:'تذكير اختياري وهادئ بقيام الليل',importance:Importance.defaultImportance,priority:Priority.defaultPriority),iOS:DarwinNotificationDetails());
  final now=DateTime.now();
  for(var offset=0;offset<_days;offset++){
   final date=DateTime(now.year,now.month,now.day+offset);
   final next=DateTime(date.year,date.month,date.day+1);
   final today=calculationService.calculate(coordinates:coordinates,date:date,madhab:madhab);
   final tomorrow=calculationService.calculate(coordinates:coordinates,date:next,madhab:madhab);
   final window=NightPrayerWindow.calculate(today:today,tomorrow:tomorrow);
   if(window==null)continue;
   final DateTime at=switch(kind){
    NightPrayerReminder.thirdLast=>window.thirdLastStart,
    NightPrayerReminder.ishaStart=>window.isha,
    NightPrayerReminder.beforeFajr=>window.fajr.subtract(Duration(minutes:before)),
    NightPrayerReminder.off=>window.thirdLastStart,
   };
   if(!at.isAfter(now))continue;
   await _plugin.zonedSchedule(_id+offset,'موعد هادئ لقيام الليل','إن رغبت، هذا وقت مناسب للقيام والوتر.',tz.TZDateTime.from(at,tz.local),details,androidScheduleMode:AndroidScheduleMode.exactAllowWhileIdle,payload:'night_prayer',uiLocalNotificationDateInterpretation:UILocalNotificationDateInterpretation.absoluteTime);
  }
 }
}
'''
(d/"night_prayer_service.dart").write_text(service,encoding="utf-8")
ui=root/"lib/features/prayers/presentation"
card=r'''import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/location_service.dart';
import '../domain/prayer_schedule.dart';
import '../data/night_prayer_service.dart';
import 'prayer_providers.dart';

final nightPrayerServiceProvider=Provider<NightPrayerNotificationService>((ref)=>NightPrayerNotificationService());
class NightPrayerCard extends ConsumerStatefulWidget {
 const NightPrayerCard({super.key});
 @override ConsumerState<NightPrayerCard> createState()=>_NightPrayerCardState();
}
class _NightPrayerCardState extends ConsumerState<NightPrayerCard>{
 bool _enabled=true,_loading=true;
 NightPrayerReminder _kind=NightPrayerReminder.thirdLast;
 int _target=8,_witr=1,_before=30;
 @override void initState(){super.initState();_load();}
 Future<void> _load() async {
  final s=ref.read(nightPrayerServiceProvider);
  try{await s.initialize();_enabled=await s.enabled();_kind=await s.reminderKind();_target=await s.qiyamTarget();_witr=await s.witrChoice();_before=await s.beforeFajrMinutes();}
  finally{if(mounted){setState(()=>_loading=false);await _reschedule();}}
 }
 Future<void> _reschedule() async {
  try{
   final today=await ref.read(prayerScheduleProvider.future);
   await ref.read(nightPrayerServiceProvider).rescheduleUpcoming(coordinates:DeviceCoordinates(latitude:today.latitude,longitude:today.longitude),madhab:ref.read(madhabProvider),calculationService:ref.read(prayerCalculationServiceProvider));
  }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('تعذر حساب موعد قيام الليل. تحقق من الموقع ومواقيت الصلاة.')));}
 }
 String _clock(DateTime d)=>d.hour.toString().padLeft(2,'0')+':'+d.minute.toString().padLeft(2,'0');
 @override Widget build(BuildContext context){
  final schedule=ref.watch(prayerScheduleProvider);
  ref.listen(prayerScheduleProvider,(a,b){b.whenData((_)=>_reschedule());});
  return Card(child:Padding(padding:const EdgeInsets.all(16),child:_loading?const Center(child:CircularProgressIndicator()):Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Row(children:[const Icon(Icons.nights_stay_rounded),const SizedBox(width:8),Expanded(child:Text('قيام الليل والوتر',style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold))),Switch(value:_enabled,onChanged:(v)async{setState(()=>_enabled=v);await ref.read(nightPrayerServiceProvider).setEnabled(v);await _reschedule();})]),
   const Text('نافذة القيام تبدأ بعد العشاء وتنتهي عند الفجر. الثلث الأخير محسوب من المغرب إلى الفجر.'),
   schedule.when(loading:()=>const LinearProgressIndicator(),error:(_,__)=>const Text('فعّل الموقع لحساب الموعد.'),data:(today){
    final now=DateTime.now();
    final coordinates=DeviceCoordinates(latitude:today.latitude,longitude:today.longitude);
    final todayFajr=today.events.firstWhere((e)=>e.name==PrayerName.fajr).time;
    final bool beforeFajr=now.isBefore(todayFajr);
    final previousDate=DateTime(now.year,now.month,now.day-1);
    final tomorrowDate=DateTime(now.year,now.month,now.day+1);
    final previous=beforeFajr?ref.read(prayerCalculationServiceProvider).calculate(coordinates:coordinates,date:previousDate,madhab:ref.read(madhabProvider)):today;
    final next=beforeFajr?today:ref.read(prayerCalculationServiceProvider).calculate(coordinates:coordinates,date:tomorrowDate,madhab:ref.read(madhabProvider));
    final w=NightPrayerWindow.calculate(today:previous,tomorrow:next);
    if(w==null)return const Text('تعذر حساب نافذة الليل من المواقيت الحالية.');
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
     const SizedBox(height:8),_line('بداية القيام بعد العشاء',_clock(w.isha)),_line('بداية الثلث الأخير',_clock(w.thirdLastStart)),_line('الفجر',_clock(w.fajr)),
     const SizedBox(height:8),
     DropdownButtonFormField<NightPrayerReminder>(value:_kind,decoration:const InputDecoration(labelText:'موعد التذكير'),items:const [
      DropdownMenuItem(value:NightPrayerReminder.thirdLast,child:Text('بداية الثلث الأخير')),
      DropdownMenuItem(value:NightPrayerReminder.ishaStart,child:Text('بعد العشاء')),
      DropdownMenuItem(value:NightPrayerReminder.beforeFajr,child:Text('قبل الفجر بمدة')),
      DropdownMenuItem(value:NightPrayerReminder.off,child:Text('بدون تذكير')),
     ],onChanged:(v)async{if(v==null)return;setState(()=>_kind=v);await ref.read(nightPrayerServiceProvider).setReminderKind(v);await _reschedule();}),
     if(_kind==NightPrayerReminder.beforeFajr)DropdownButtonFormField<int>(value:_before,decoration:const InputDecoration(labelText:'قبل الفجر'),items:const [15,30,45,60,90,120].map((v)=>DropdownMenuItem(value:v,child:Text(v.toString()+' دقيقة'))).toList(),onChanged:(v)async{if(v==null)return;setState(()=>_before=v);await ref.read(nightPrayerServiceProvider).setBeforeFajrMinutes(v);await _reschedule();}),
     DropdownButtonFormField<int>(value:_target,decoration:const InputDecoration(labelText:'هدف ركعات القيام (اختياري)'),items:List.generate(20,(i)=>2*(i+1)).map((v)=>DropdownMenuItem(value:v,child:Text(v.toString()+' ركعة'))).toList(),onChanged:(v)async{if(v==null)return;setState(()=>_target=v);await ref.read(nightPrayerServiceProvider).setQiyamTarget(v);}),
     DropdownButtonFormField<int>(value:_witr,decoration:const InputDecoration(labelText:'تفضيل عدد ركعات الوتر'),items:const [1,3].map((v)=>DropdownMenuItem(value:v,child:Text(v.toString()+' ركعة'))).toList(),onChanged:(v)async{if(v==null)return;setState(()=>_witr=v);await ref.read(nightPrayerServiceProvider).setWitrChoice(v);}),
     const SizedBox(height:8),const Text('هذه تفضيلات شخصية للتذكير والمتابعة، وليست فتوى أو تحديدًا لعدد ملزم.'),
    ]);
   }),
  ])));
 }
 Widget _line(String label,String value)=>Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Row(children:[Expanded(child:Text(label)),Text(value,style:const TextStyle(fontWeight:FontWeight.bold))]));
}
'''
(ui/"night_prayer_card.dart").write_text(card,encoding="utf-8")
screen=ui/"prayers_screen.dart"
s=screen.read_text(encoding="utf-8")
if "NightPrayerCard" not in s:
 s=s.replace("import 'adhan_settings_card.dart';","import 'adhan_settings_card.dart';\nimport 'night_prayer_card.dart';",1)
 s=s.replace("          const AdhanSettingsCard(),","          const NightPrayerCard(),\n          const SizedBox(height: 12),\n          const AdhanSettingsCard(),",1)
 screen.write_text(s,encoding="utf-8")

test = root / "test/features/prayers/night_prayer_window_test.dart"
test.parent.mkdir(parents=True, exist_ok=True)
test.write_text(r'''import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/prayers/data/night_prayer_service.dart';
import 'package:thakkirni/features/prayers/domain/prayer_schedule.dart';

void main() {
  group('NightPrayerWindow', () {
    test('calculates the last third from sunset to next Fajr', () {
      final today = DateTime.now();
      final sunset = DateTime(today.year, today.month, today.day, 18);
      final isha = DateTime(today.year, today.month, today.day, 19, 30);
      final fajr = DateTime(today.year, today.month, today.day + 1, 4, 30);
      final nextSunset = DateTime(today.year, today.month, today.day + 1, 18);
      final nextIsha = DateTime(today.year, today.month, today.day + 1, 19, 30);
      PrayerSchedule schedule(DateTime f, DateTime m, DateTime i) => PrayerSchedule(
        events: [
          PrayerEvent(name: PrayerName.fajr, time: f, isPrayer: true),
          PrayerEvent(name: PrayerName.maghrib, time: m, isPrayer: true),
          PrayerEvent(name: PrayerName.isha, time: i, isPrayer: true),
        ],
        nextPrayer: PrayerEvent(name: PrayerName.fajr, time: f, isPrayer: true),
        coordinatesLabel: 'test', latitude: 30, longitude: 31, calculatedAt: today,
      );
      final result = NightPrayerWindow.calculate(
        today: schedule(DateTime(today.year, today.month, today.day, 4, 30), sunset, isha),
        tomorrow: schedule(fajr, nextSunset, nextIsha),
      );
      expect(result, isNotNull);
      expect(result!.maghrib, sunset);
      expect(result.fajr, fajr);
      expect(result.thirdLastStart, fajr.subtract(Duration(milliseconds: fajr.difference(sunset).inMilliseconds ~/ 3)));
      expect(result.isha, isha);
    });
  });
}
''', encoding="utf-8")


home=root/"lib/features/home/presentation/home_screen.dart"
hs=home.read_text(encoding="utf-8")
if "NightPrayerHomeCard" not in hs:
 hs=hs.replace("import '../../tasbih/presentation/tasbih_screen.dart';","import '../../tasbih/presentation/tasbih_screen.dart';\nimport '../../prayers/presentation/night_prayer_card.dart';\nimport '../../prayers/presentation/prayer_providers.dart';",1)
 hs=hs.replace("        _PrayerCard(),\n        const SizedBox(height: 20),","        _PrayerCard(),\n        const SizedBox(height: 10),\n        NightPrayerHomeCard(onTap: () => onNavigate(4)),\n        const SizedBox(height: 20),",1)
 hs += r'''

class NightPrayerHomeCard extends ConsumerWidget {
  const NightPrayerHomeCard({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(prayerScheduleProvider);
    return Card(child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
        const Icon(Icons.nights_stay_rounded, size: 30),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('قيام الليل والوتر', style: TextStyle(fontWeight: FontWeight.bold)),
          schedule.when(
            loading: () => const Text('جارٍ حساب موعد الليلة…'),
            error: (_, __) => const Text('افتح مواقيت الصلاة لتحديد الموقع'),
            data: (today) {
              final now = DateTime.now();
              final coordinates = DeviceCoordinates(latitude: today.latitude, longitude: today.longitude);
              final todayFajr = today.events.firstWhere((event) => event.name == PrayerName.fajr).time;
              final beforeFajr = now.isBefore(todayFajr);
              final previousDate = DateTime(now.year, now.month, now.day - 1);
              final tomorrowDate = DateTime(now.year, now.month, now.day + 1);
              final startSchedule = beforeFajr
                  ? ref.read(prayerCalculationServiceProvider).calculate(coordinates: coordinates, date: previousDate, madhab: ref.read(madhabProvider))
                  : today;
              final endSchedule = beforeFajr
                  ? today
                  : ref.read(prayerCalculationServiceProvider).calculate(coordinates: coordinates, date: tomorrowDate, madhab: ref.read(madhabProvider));
              final window = NightPrayerWindow.calculate(today: startSchedule, tomorrow: endSchedule);
              if (window == null) return const Text('تعذر حساب الموعد حاليًا');
              final h = window.thirdLastStart.hour.toString().padLeft(2, '0');
              final m = window.thirdLastStart.minute.toString().padLeft(2, '0');
              return Text('بداية الثلث الأخير: $h:$m');
            },
          ),
        ])),
        const Icon(Icons.chevron_left),
      ])),
    ));
  }
}
'''
 hs=hs.replace("import '../../prayers/presentation/night_prayer_card.dart';","import '../../prayers/data/night_prayer_service.dart';\nimport '../../prayers/data/location_service.dart';",1)
 hs=hs.replace("import '../../prayers/data/location_service.dart';","import '../../prayers/data/location_service.dart';\nimport '../../prayers/domain/prayer_schedule.dart';",1)
 # The home prayer card is already integrated; migrate only legacy source.
 if "class _PrayerCard extends StatelessWidget" in hs:
  # Replace the old static location placeholder with the live next-prayer summary.
  hs=hs.replace("        _PrayerCard(),","        _PrayerCard(onTap: () => onNavigate(4)),",1)
  start=hs.index("class _PrayerCard extends StatelessWidget")
  # Keep the daily habit card outside the prayer-card replacement range.
  # The previous boundary used NightPrayerHomeCard, which occurs after
  # _DailyHabitCard and silently deleted that class during CI preparation.
  habit_marker="\nclass _DailyHabitCard extends StatelessWidget {"
  if hs.count(habit_marker) != 1:
   raise SystemExit("Expected exactly one _DailyHabitCard declaration; refusing to overwrite the home screen.")
  end=hs.index(habit_marker,start)
  prayer_card=r"""
 class _PrayerCard extends ConsumerWidget {
   const _PrayerCard({this.onTap});
   final VoidCallback? onTap;
   String _time(DateTime value) {
     final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
     final period = value.hour < 12 ? 'ص' : 'م';
     return '${hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')} $period';
   }
   @override
   Widget build(BuildContext context, WidgetRef ref) {
     final schedule = ref.watch(prayerScheduleProvider);
     return Card(
       color: AppColors.darkCard,
       child: InkWell(
         onTap: onTap,
         borderRadius: BorderRadius.circular(22),
         child: Padding(
           padding: const EdgeInsets.all(16),
           child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
             Row(children: [
               const Icon(Icons.mosque_outlined, color: AppColors.iceBlue),
               const SizedBox(width: 8),
               Expanded(child: Text(appText(context, 'مواقيت الصلاة', 'Prayer times'),
                   style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
               const Icon(Icons.chevron_left, color: Colors.white70),
             ]),
             const SizedBox(height: 10),
             schedule.when(
               loading: () => const Text('جارٍ تحديد موقعك وحساب المواقيت…', style: TextStyle(color: Colors.white70)),
               error: (_, __) => Text(appText(context, 'اسمح باستخدام الموقع لعرض الصلاة القادمة', 'Allow location access to show the next prayer'),
                   style: const TextStyle(color: Colors.white70)),
               data: (value) => Row(children: [
                 Expanded(child: Text('الصلاة القادمة: ${value.nextPrayer.arabicName}',
                     style: const TextStyle(color: Colors.white70))),
                 Text(_time(value.nextPrayer.time),
                     style: const TextStyle(color: AppColors.iceBlue, fontSize: 25, fontWeight: FontWeight.w700)),
               ]),
             ),
           ]),
         ),
       ),
     );
   }
 }
 """
  hs=hs[:start]+prayer_card+hs[end:]
  home.write_text(hs,encoding="utf-8")
 if hs.count("class _DailyHabitCard extends StatelessWidget") != 1:
  raise SystemExit("Daily habit card was not preserved exactly once.")

print("Night prayer card, reminder service and calculation test installed")
