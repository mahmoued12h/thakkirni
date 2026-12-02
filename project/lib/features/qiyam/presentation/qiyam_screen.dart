// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/app_strings.dart';

class QiyamScreen extends ConsumerStatefulWidget {
  const QiyamScreen({super.key});
  @override
  ConsumerState<QiyamScreen> createState() => _QiyamScreenState();
}

class _QiyamScreenState extends ConsumerState<QiyamScreen> {
  final _qiyam = TextEditingController(text: '0');
  final _witr = TextEditingController(text: '0');
  bool _saving = false;
  String _key(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final row = await (ref.read(appDatabaseProvider).select(ref.read(appDatabaseProvider).nightPrayerLogs)..where((r) => r.dateKey.equals(_key(DateTime.now())))).getSingleOrNull();
    if (!mounted || row == null) return;
    _qiyam.text = row.qiyamRakaat.toString(); _witr.text = row.witrRakaat.toString(); setState(() {});
  }
  Future<void> _save() async {
    final q = int.tryParse(_qiyam.text) ?? -1, w = int.tryParse(_witr.text) ?? -1;
    if (q < 0 || w < 0 || q > 100 || w > 20) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(appText(context, 'أدخل عددًا صحيحًا مناسبًا.', 'Enter a valid number.')))); return; }
    setState(() => _saving = true);
    final db = ref.read(appDatabaseProvider), now = DateTime.now(), key = _key(now);
    try {
      await db.into(db.nightPrayerLogs).insertOnConflictUpdate(NightPrayerLogsCompanion.insert(dateKey: key, qiyamRakaat: Value(q), witrRakaat: Value(w), updatedAt: now));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(appText(context, 'تم حفظ سجل الليلة.', 'Tonight’s record was saved.'))));
    } finally { if (mounted) setState(() => _saving = false); }
  }
  @override
  void dispose() { _qiyam.dispose(); _witr.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final ar = AppStrings.of(context).isArabic;
    return Scaffold(appBar: AppBar(title: Text(ar ? 'قيام الليل' : 'Qiyam al-Layl')), body: ListView(padding: const EdgeInsets.all(18), children: [
      Text(ar ? 'سجّل عبادتك بهدوء وخصوصية، دون ضغط أو مقارنة.' : 'Record your worship privately, without pressure or comparison.'),
      const SizedBox(height: 18),
      TextField(controller: _qiyam, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: ar ? 'ركعات قيام الليل' : 'Qiyam rak‘ahs', border: const OutlineInputBorder())),
      const SizedBox(height: 12),
      TextField(controller: _witr, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: ar ? 'ركعات الوتر' : 'Witr rak‘ahs', border: const OutlineInputBorder())),
      const SizedBox(height: 18),
      FilledButton.icon(onPressed: _saving ? null : _save, icon: const Icon(Icons.save_outlined), label: Text(ar ? 'حفظ سجل اليوم' : 'Save today')),
      const SizedBox(height: 12),
      Text(ar ? 'يمكنك تعديل أرقام اليوم وحفظها مرة أخرى.' : 'You can edit today’s numbers and save again.', style: Theme.of(context).textTheme.bodySmall),
    ]));
  }
}
