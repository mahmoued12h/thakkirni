// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import '../../../core/localization/digits.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';
import '../domain/hijri_date.dart';
import '../domain/hijri_occasions.dart';

class HijriCalendarScreen extends StatefulWidget {
  const HijriCalendarScreen({super.key});

  @override
  State<HijriCalendarScreen> createState() => _HijriCalendarScreenState();
}

class _HijriCalendarScreenState extends State<HijriCalendarScreen> {
  late DateTime _selectedDate;
  late DateTime _visibleMonth;
  // merged: Gregorian day with the Hijri day under it. hijri: Hijri day first.
  // separate: Gregorian only in the grid; Hijri shows in the selected-date card.
  String _mode = 'merged';
  static const _modeKey = 'calendar_display_mode';
  /// Shift applied to the Hijri calculation so it matches what the user follows.
  int _hijriOffset = 0;
  static const _offsetKey = 'hijri_offset_days';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _visibleMonth = DateTime(now.year, now.month);
    _loadMode();
    _loadOffset();
  }

  Future<void> _loadOffset() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_offsetKey);
    if (mounted && saved != null && saved >= -2 && saved <= 2) {
      setState(() => _hijriOffset = saved);
    }
  }

  Future<void> _setOffset(int value) async {
    final clamped = value.clamp(-2, 2);
    setState(() => _hijriOffset = clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_offsetKey, clamped);
  }

  Future<void> _loadMode() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_modeKey);
    if (mounted && (saved == 'merged' || saved == 'hijri' || saved == 'separate')) setState(() => _mode = saved!);
  }

  Future<void> _setMode(String mode) async {
    setState(() => _mode = mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_modeKey, mode);
  }

  void _changeMonth(int amount) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + amount);
      final lastDay = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
      _selectedDate = DateTime(_visibleMonth.year, _visibleMonth.month,
          _selectedDate.day.clamp(1, lastDay));
    });
  }

  String _digits(String value, bool arabic) {
    return localizeDigits(value, arabicLocale: arabic);
  }

  String _monthLabel(DateTime date, bool arabic) {
    final names = arabic
        ? const ['يناير','فبراير','مارس','أبريل','مايو','يونيو','يوليو','أغسطس','سبتمبر','أكتوبر','نوفمبر','ديسمبر']
        : const ['January','February','March','April','May','June','July','August','September','October','November','December'];
    return '${names[date.month - 1]} ${_digits(date.year.toString(), arabic)}';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final arabic = strings.isArabic;
    final hijri = HijriDate.fromGregorian(_selectedDate, offsetDays: _hijriOffset);
    final gregorian = MaterialLocalizations.of(context).formatFullDate(_selectedDate);
    final hijriLabel = '${_digits(hijri.day.toString(), arabic)} ${hijri.monthName(arabic: arabic)} ${_digits(hijri.year.toString(), arabic)} ${arabic ? 'هـ تقريبًا' : 'AH (approx.)'}';
    final firstWeekday = DateTime(_visibleMonth.year, _visibleMonth.month, 1).weekday % 7;
    final daysInMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final today = DateTime.now();
    final todayKey = DateTime(today.year, today.month, today.day);

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(strings.calendar, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: 'merged', label: Text(arabic ? 'مدمج' : 'Merged')),
            ButtonSegment(value: 'hijri', label: Text(arabic ? 'هجري أولًا' : 'Hijri first')),
            ButtonSegment(value: 'separate', label: Text(arabic ? 'منفصل' : 'Separate')),
          ],
          selected: {_mode},
          onSelectionChanged: (v) => _setMode(v.first),
        ),
        Row(children: [
          Expanded(
            child: Text(
              arabic
                  ? 'ضبط الهجري ليطابق تقويم مسجدك (± يومين)'
                  : 'Shift the Hijri date to match your mosque (±2 days)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          IconButton(
            tooltip: arabic ? 'يوم قبل' : 'One day earlier',
            onPressed: _hijriOffset > -2 ? () => _setOffset(_hijriOffset - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('${_hijriOffset > 0 ? '+' : ''}$_hijriOffset'),
          IconButton(
            tooltip: arabic ? 'يوم بعد' : 'One day later',
            onPressed: _hijriOffset < 2 ? () => _setOffset(_hijriOffset + 1) : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ]),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              Row(children: [
                IconButton(tooltip: arabic ? 'الشهر السابق' : 'Previous month', onPressed: () => _changeMonth(-1), icon: const Icon(Icons.chevron_left)),
                Expanded(child: Text(_monthLabel(_visibleMonth, arabic), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
                IconButton(tooltip: arabic ? 'الشهر التالي' : 'Next month', onPressed: () => _changeMonth(1), icon: const Icon(Icons.chevron_right)),
              ]),
              const SizedBox(height: 8),
              Row(children: (arabic ? const ['ح','ن','ث','ر','خ','ج','س'] : const ['S','M','T','W','T','F','S']).map((day) => Expanded(child: Center(child: Text(day, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Theme.of(context).colorScheme.secondary))))).toList()),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: firstWeekday + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 5, crossAxisSpacing: 5, childAspectRatio: .86),
                itemBuilder: (context, index) {
                  if (index < firstWeekday) return const SizedBox.shrink();
                  final day = index - firstWeekday + 1;
                  final date = DateTime(_visibleMonth.year, _visibleMonth.month, day);
                  final dateHijri = HijriDate.fromGregorian(date, offsetDays: _hijriOffset);
                  final selected = date == _selectedDate;
                  final isToday = date == todayKey;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _selectedDate = date),
                    child: Container(
                      decoration: BoxDecoration(
                        color: selected ? Theme.of(context).colorScheme.primary : null,
                        borderRadius: BorderRadius.circular(12),
                        border: isToday && !selected ? Border.all(color: Theme.of(context).colorScheme.secondary, width: 1.5) : null,
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(_digits((_mode == 'hijri' ? dateHijri.day : day).toString(), arabic), style: TextStyle(fontWeight: selected || isToday ? FontWeight.bold : FontWeight.normal, color: selected ? Theme.of(context).colorScheme.onPrimary : null)),
                        if (_mode != 'separate') ...[
                          const SizedBox(height: 2),
                          Text(_digits((_mode == 'hijri' ? day : dateHijri.day).toString(), arabic), style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 9, color: selected ? Theme.of(context).colorScheme.onPrimary.withValues(alpha: .8) : Theme.of(context).colorScheme.secondary)),
                        ],
                        if (isNotableHijriDay(dateHijri))
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.secondary,
                            ),
                          ),
                      ]),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Card(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: ListTile(
                  leading: const Icon(Icons.calendar_month_rounded),
                  title: Text(hijriLabel, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(gregorian, textAlign: TextAlign.end),
                ),
              ),
              if (hijriOccasions(hijri, _selectedDate.weekday).isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final o in hijriOccasions(hijri, _selectedDate.weekday))
                        Chip(label: Text(arabic ? o.ar : o.en)),
                    ],
                  ),
                ),
              OutlinedButton.icon(
                onPressed: () => setState(() {
                  final now = DateTime.now();
                  _selectedDate = DateTime(now.year, now.month, now.day);
                  _visibleMonth = DateTime(now.year, now.month);
                }),
                icon: const Icon(Icons.today),
                label: Text(arabic ? 'العودة إلى اليوم' : 'Back to today'),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline),
            const SizedBox(width: 10),
            Expanded(child: Text(arabic
                ? 'التقويم يعرض التاريخين الميلادي والهجري الحسابي بصورة تفاعلية. قد يختلف التاريخ الهجري عن التقويم الرسمي في بلدك بيوم أو أكثر؛ لا تعتمد عليه وحده لتحديد بدايات الشهور أو المناسبات الشرعية.'
                : 'Browse Gregorian and calculated Hijri dates interactively. The calculated date may differ from your local official calendar by a day or more; do not use it alone to determine religious observances.')),
          ]),
        )),
      ],
    );
  }
}
