// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kPrayerLogNames = <String, String>{
  'fajr': 'الفجر',
  'dhuhr': 'الظهر',
  'asr': 'العصر',
  'maghrib': 'المغرب',
  'isha': 'العشاء',
};

String prayerLogDayKey(DateTime d) =>
    'prayer_log_${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const kQadaKey = 'qada_count';

/// Today's five-prayer tick list plus a simple qada counter. Stored only on
/// this device. It is a personal tracker, not a ruling.
class PrayerLogCard extends StatefulWidget {
  const PrayerLogCard({super.key});

  @override
  State<PrayerLogCard> createState() => _PrayerLogCardState();
}

class _PrayerLogCardState extends State<PrayerLogCard> {
  Set<String> _done = {};
  int _qada = 0;
  late String _key;

  @override
  void initState() {
    super.initState();
    _key = prayerLogDayKey(DateTime.now());
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _done = (prefs.getStringList(_key) ?? const <String>[]).toSet();
      _qada = prefs.getInt(kQadaKey) ?? 0;
    });
  }

  Future<void> _toggle(String id, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    final next = {..._done};
    value ? next.add(id) : next.remove(id);
    await prefs.setStringList(_key, next.toList());
    if (mounted) setState(() => _done = next);
  }

  Future<void> _setQada(int value) async {
    final v = value < 0 ? 0 : value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(kQadaKey, v);
    if (mounted) setState(() => _qada = v);
  }

  Future<void> _editQada() async {
    final controller = TextEditingController(text: '$_qada');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('عدد الصلوات الفائتة'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            autofocus: true,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, int.tryParse(controller.text.trim())),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (result != null) await _setQada(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('صلواتي اليوم', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${_done.length} من ٥ · محفوظ على جهازك فقط', style: theme.textTheme.bodySmall),
            for (final e in kPrayerLogNames.entries)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(e.value),
                value: _done.contains(e.key),
                onChanged: (v) => _toggle(e.key, v ?? false),
              ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: Text('الصلوات الفائتة (قضاء): $_qada', style: theme.textTheme.titleSmall),
                ),
                IconButton(
                  tooltip: 'قضيت صلاة',
                  onPressed: _qada > 0 ? () => _setQada(_qada - 1) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                IconButton(
                  tooltip: 'أضف صلاة فائتة',
                  onPressed: () => _setQada(_qada + 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                IconButton(
                  tooltip: 'تعديل العدد',
                  onPressed: _editQada,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
