// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_palettes.dart';
import '../domain/habit_logic.dart';

const _habitsKey = 'habits_v1';

/// Private daily habit tracker. Everything stays on this device. The user
/// names their own habits; the suggestions are only short names, not rulings.
class HabitScreen extends StatefulWidget {
  const HabitScreen({super.key});
  @override
  State<HabitScreen> createState() => _HabitScreenState();
}

class _Habit {
  _Habit(this.id, this.name, this.done);
  final String id;
  String name;
  final Set<String> done;
}

class _HabitScreenState extends State<HabitScreen> {
  final List<_Habit> _habits = [];
  bool _loading = true;

  static const _suggestions = [
    ('ورد القرآن', 'Quran reading'),
    ('أذكار الصباح', 'Morning adhkar'),
    ('أذكار المساء', 'Evening adhkar'),
    ('صلاة الوتر', 'Witr prayer'),
    ('الصدقة', 'Charity'),
    ('الاستغفار', 'Istighfar'),
    ('صيام الاثنين والخميس', 'Fasting Mon/Thu'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_habitsKey);
      if (raw != null) {
        final data = jsonDecode(raw) as List;
        for (final item in data) {
          final m = item as Map;
          _habits.add(_Habit(
            m['id'] as String,
            m['name'] as String,
            ((m['done'] as List?) ?? const []).map((e) => e as String).toSet(),
          ));
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _habitsKey,
        jsonEncode([
          for (final h in _habits) {'id': h.id, 'name': h.name, 'done': h.done.toList()..sort()},
        ]),
      );
    } catch (_) {}
  }

  Future<void> _add(String name) async {
    final clean = name.trim();
    if (clean.isEmpty || _habits.length >= 30) return;
    setState(() => _habits.add(_Habit(DateTime.now().microsecondsSinceEpoch.toString(), clean, <String>{})));
    await _save();
  }

  Future<void> _askName() async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(appText(dialogContext, 'عادة جديدة', 'New habit')),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: appText(dialogContext, 'اسم العادة', 'Habit name'), border: const OutlineInputBorder()),
          onSubmitted: (v) => Navigator.pop(dialogContext, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(appText(dialogContext, 'إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: Text(appText(dialogContext, 'إضافة', 'Add'))),
        ],
      ),
    );
    controller.dispose();
    if (value != null) await _add(value);
  }

  Future<void> _toggle(_Habit h, DateTime day) async {
    final key = habitDayKey(day);
    setState(() {
      if (!h.done.remove(key)) h.done.add(key);
    });
    await _save();
  }

  Future<void> _delete(_Habit h) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(appText(dialogContext, 'حذف "${h.name}"؟', 'Delete "${h.name}"?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(appText(dialogContext, 'لا', 'No'))),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(appText(dialogContext, 'حذف', 'Delete'))),
        ],
      ),
    );
    if (ok == true) {
      setState(() => _habits.remove(h));
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final today = DateTime.now();
    final arabic = AppStrings.of(context).isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'متتبع العادات', 'Habit tracker'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _askName,
        icon: const Icon(Icons.add_rounded),
        label: Text(appText(context, 'عادة جديدة', 'New habit')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Text(
                  appText(context, 'سجّل ما التزمت به كل يوم. كل شيء يبقى على جهازك فقط.', 'Mark what you kept each day. Everything stays on this device.'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (_habits.isEmpty) ...[
                  Text(appText(context, 'ابدأ بعادة واحدة صغيرة:', 'Start with one small habit:')),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final s in _suggestions)
                      ActionChip(label: Text(arabic ? s.$1 : s.$2), onPressed: () => _add(arabic ? s.$1 : s.$2)),
                  ]),
                ],
                for (final h in _habits)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 8, 12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(h.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                          IconButton(tooltip: appText(context, 'حذف', 'Delete'), onPressed: () => _delete(h), icon: const Icon(Icons.delete_outline_rounded)),
                        ]),
                        Text(
                          appText(
                            context,
                            'الأيام المتتالية: ${habitCurrentStreak(h.done, today)} · أفضل مدة: ${habitBestStreak(h.done)}',
                            'Streak: ${habitCurrentStreak(h.done, today)} · Best: ${habitBestStreak(h.done)}',
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          for (var i = 6; i >= 0; i--)
                            _DayDot(
                              day: DateTime(today.year, today.month, today.day - i),
                              done: h.done.contains(habitDayKey(DateTime(today.year, today.month, today.day - i))),
                              color: pal.accent,
                              isToday: i == 0,
                              onTap: () => _toggle(h, DateTime(today.year, today.month, today.day - i)),
                            ),
                        ]),
                      ]),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.day, required this.done, required this.color, required this.isToday, required this.onTap});
  final DateTime day;
  final bool done;
  final Color color;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? color : Colors.transparent,
            border: Border.all(color: isToday ? color : pal.line, width: isToday ? 2 : 1),
          ),
          child: done ? Icon(Icons.check_rounded, size: 20, color: pal.onAccent) : null,
        ),
        const SizedBox(height: 3),
        Text('${day.day}', style: Theme.of(context).textTheme.labelSmall),
      ]),
    );
  }
}
