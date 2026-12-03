// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_strings.dart';
import '../../core/localization/digits.dart';
import '../calendar/domain/hijri_date.dart';
import '../prayers/domain/prayer_schedule.dart';
import '../prayers/presentation/prayer_providers.dart';

/// Ramadan companion: iftar and suhoor countdown, a 30-day imsakiya from the
/// on-device prayer calculation, and a simple khatma plan. Times follow the
/// prayer method chosen in the app. Imsak is shown as Fajr minus a fixed
/// margin chosen by the user, and is approximate.
class RamadanScreen extends ConsumerStatefulWidget {
  const RamadanScreen({super.key});

  @override
  ConsumerState<RamadanScreen> createState() => _RamadanScreenState();
}

class _DayRow {
  _DayRow(this.date, this.fajr, this.maghrib);
  final DateTime date;
  final DateTime fajr;
  final DateTime maghrib;
}

class _RamadanScreenState extends ConsumerState<RamadanScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now();
  List<_DayRow>? _rows;
  String? _error;
  int _imsakMargin = 10;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final location = await ref.read(locationServiceProvider).getCurrentCoordinates();
      final service = ref.read(prayerCalculationServiceProvider);
      final madhab = ref.read(madhabProvider);
      final rows = <_DayRow>[];
      for (var i = 0; i < 31; i++) {
        final s = service.calculate(coordinates: location, dayOffset: i, madhab: madhab);
        DateTime t(PrayerName n) => s.events.firstWhere((e) => e.name == n).time;
        final f = t(PrayerName.fajr);
        rows.add(_DayRow(DateTime(f.year, f.month, f.day), f, t(PrayerName.maghrib)));
      }
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذر حساب المواقيت. تأكد من الموقع أو اختر مدينة من شاشة المواقيت.');
    }
  }

  String _n(String v) => localizeDigits(v, arabicLocale: Localizations.localeOf(context).languageCode == 'ar');

  String _hm(DateTime t) => _n('${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');

  String _dur(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
    return _n('${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}');
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final hijri = HijriDate.fromGregorian(_now);
    final inRamadan = hijri.month == 9;
    Widget body;
    if (_error != null) {
      body = Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)));
    } else if (rows == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      // Next event: today's fajr or maghrib, otherwise tomorrow's fajr.
      String label = '';
      Duration? left;
      for (final r in rows) {
        final fajr = r.fajr.subtract(Duration(minutes: _imsakMargin));
        if (fajr.isAfter(_now)) {
          label = 'السحور ينتهي (الإمساك) بعد';
          left = fajr.difference(_now);
          break;
        }
        if (r.maghrib.isAfter(_now)) {
          label = 'الإفطار بعد';
          left = r.maghrib.difference(_now);
          break;
        }
      }
      final today = DateTime(_now.year, _now.month, _now.day);
      body = ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(label, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(left == null ? '' : _dur(left), style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    inRamadan
                        ? 'اليوم ${_n(hijri.day.toString())} من رمضان (بالتقويم الحسابي التقريبي)'
                        : 'الجدول التالي يبدأ من اليوم. رمضان بالتقويم الحسابي في الشهر التاسع الهجري.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('هامش الإمساك قبل الفجر:'),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: _imsakMargin,
                items: const [0, 5, 10, 15].map((v) => DropdownMenuItem(value: v, child: Text('$v د'))).toList(),
                onChanged: (v) => setState(() => _imsakMargin = v ?? 10),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('إمساكية ٣٠ يومًا', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Table(
            columnWidths: const {0: FlexColumnWidth(1.2)},
            children: [
              TableRow(children: [
                for (final h in ['التاريخ', 'إمساك', 'فجر', 'مغرب'])
                  Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(h, style: const TextStyle(fontWeight: FontWeight.bold))),
              ]),
              for (final r in rows.take(30))
                TableRow(
                  decoration: r.date == today ? BoxDecoration(color: Theme.of(context).colorScheme.primary.withValues(alpha: .12)) : null,
                  children: [
                    for (final c in [
                      _n('${r.date.day}/${r.date.month}'),
                      _hm(r.fajr.subtract(Duration(minutes: _imsakMargin))),
                      _hm(r.fajr),
                      _hm(r.maghrib),
                    ])
                      Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Text(c)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('خطة ختمة في شهر', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text('المصحف ٦٠٤ صفحة. لختمة في ٣٠ يومًا اقرأ نحو ٢٠ صفحة يوميًا (جزء واحد تقريبًا)، أي نحو أربع صفحات بعد كل صلاة من الخمس. وزّعها كما يناسبك.'),
          const SizedBox(height: 16),
          Text(
            'المواقيت محسوبة على جهازك بطريقة الحساب المختارة في التطبيق، وقد تختلف دقيقة أو دقيقتين عن الإعلان المحلي. اعتمد إعلان بلدك.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      );
    }
    return Scaffold(appBar: AppBar(title: Text(appText(context, 'وضع رمضان', 'Ramadan mode'))), body: body);
  }
}
