// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../../quran/domain/mushaf_repository.dart';
import '../../quran/presentation/mushaf_reader_screen.dart';
import '../domain/khatma_plan.dart';

/// Khatma planner: pick how many days to finish the Quran, see today's pages,
/// mark them done. Everything stays on the device. It makes no religious
/// ruling; it only divides the 604 pages.
class KhatmaScreen extends StatefulWidget {
  const KhatmaScreen({super.key});

  @override
  State<KhatmaScreen> createState() => _KhatmaScreenState();
}

class _KhatmaScreenState extends State<KhatmaScreen> {
  KhatmaStore? _store;
  KhatmaPlan? _plan;
  MushafRepository? _repo; // optional: only used to show surah names
  bool _loading = true;
  int _parts = 1;
  final _customDays = TextEditingController();

  static const _presets = [30, 60, 90];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _customDays.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final store = await KhatmaStore.open();
    MushafRepository? repo;
    try {
      repo = await MushafRepository.load();
    } catch (_) {
      repo = null; // names are optional; the planner works without them
    }
    if (!mounted) return;
    setState(() {
      _store = store;
      _plan = store.load();
      _repo = repo;
      _loading = false;
    });
  }

  DateTime get _today => KhatmaPlan.dateOnly(DateTime.now());

  Future<void> _start(int days) async {
    if (days < 1 || days > 3650) return;
    final plan = KhatmaPlan(startDate: _today, targetDays: days);
    await _store?.save(plan);
    if (mounted) setState(() => _plan = plan);
  }

  Future<void> _update(KhatmaPlan plan) async {
    await _store?.save(plan);
    if (mounted) setState(() => _plan = plan);
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(appText(context, 'إعادة البدء؟', 'Start over?')),
        content: Text(appText(context, 'سيُحذف تقدمك في هذه الخطة.',
            'Your progress in this plan will be deleted.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(appText(context, 'إلغاء', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(appText(context, 'نعم', 'Yes'))),
        ],
      ),
    );
    if (ok == true) {
      await _store?.clear();
      if (mounted) setState(() => _plan = null);
    }
  }

  String _where(int page) {
    final name = _repo?.surahNameOnPage(page) ?? '';
    final label = appText(context, 'صفحة $page', 'page $page');
    return name.isEmpty ? label : '$label ($name)';
  }

  void _openReader(int page) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MushafReaderScreen(initialPage: page),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(appText(context, 'ختمة القرآن', 'Quran khatma'))),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : (_plan == null ? _buildChooser(context) : _buildPlan(context, _plan!)),
      ),
    );
  }

  Widget _buildChooser(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          appText(context, 'اختر عدد الأيام لختم المصحف (٦٠٤ صفحة)',
              'Choose how many days to finish the Quran (604 pages)'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final days in _presets)
            FilledButton.tonal(
              onPressed: () => _start(days),
              child: Text(appText(context, '$days يوماً', '$days days')),
            ),
        ]),
        const SizedBox(height: 20),
        TextField(
          controller: _customDays,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: appText(context, 'عدد أيام آخر', 'Other number of days'),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () => _start(int.tryParse(_customDays.text.trim()) ?? 0),
          child: Text(appText(context, 'ابدأ', 'Start')),
        ),
      ],
    );
  }

  Widget _buildPlan(BuildContext context, KhatmaPlan plan) {
    final today = _today;
    final range = plan.todayRange(today);
    final behind = plan.pagesBehind(today);
    final parts = plan.splitToday(today, _parts);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        LinearProgressIndicator(value: plan.completedPages / plan.totalPages),
        const SizedBox(height: 8),
        Text(appText(
          context,
          'أنجزت ${plan.completedPages} من ${plan.totalPages} صفحة',
          '${plan.completedPages} of ${plan.totalPages} pages done',
        )),
        const SizedBox(height: 20),
        if (plan.isComplete)
          Text(
            appText(context, 'ما شاء الله، أتممت الختمة. تقبّل الله منك.',
                'Mashaa Allah, you finished the khatma. May Allah accept it from you.'),
            style: Theme.of(context).textTheme.titleMedium,
          )
        else ...[
          Text(appText(context, 'ورد اليوم', "Today's reading"),
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            appText(
              context,
              'من ${_where(range!.first)} إلى ${_where(range.last)} (${range.length} صفحة)',
              'From ${_where(range.first)} to ${_where(range.last)} (${range.length} pages)',
            ),
          ),
          if (plan.isPastTarget(today))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(appText(
                  context,
                  'تجاوزت الموعد المحدد. لا بأس، هذا ما تبقى لك.',
                  'You passed the target date. That is fine, this is what remains.')),
            )
          else if (behind > 0)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(appText(
                  context,
                  'فاتك $behind صفحة، وقد وُزّع الباقي بالتساوي على الأيام المتبقية.',
                  'You are $behind pages behind; the rest is spread evenly over the days left.')),
            ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (final n in const [1, 3, 5])
              ChoiceChip(
                label: Text(n == 1
                    ? appText(context, 'مرة واحدة', 'All at once')
                    : appText(context, '$n أجزاء', '$n parts')),
                selected: _parts == n,
                onSelected: (_) => setState(() => _parts = n),
              ),
          ]),
          if (_parts > 1)
            for (var i = 0; i < parts.length; i++)
              ListTile(
                dense: true,
                title: Text(appText(
                  context,
                  'الجزء ${i + 1}: ${parts[i].first} إلى ${parts[i].last}',
                  'Part ${i + 1}: ${parts[i].first} to ${parts[i].last}',
                )),
                trailing: const Icon(Icons.menu_book_outlined),
                onTap: () => _openReader(parts[i].first),
              ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.menu_book_outlined),
                label: Text(appText(context, 'افتح المصحف', 'Open Mushaf')),
                onPressed: () => _openReader(range.first),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                icon: const Icon(Icons.check),
                label: Text(appText(context, 'أتممت ورد اليوم', 'Done for today')),
                onPressed: () => _update(plan.markTodayDone(today)),
              ),
            ),
          ]),
        ],
        const SizedBox(height: 24),
        TextButton(
          onPressed: _confirmReset,
          child: Text(appText(context, 'إعادة البدء بخطة جديدة', 'Start a new plan')),
        ),
      ],
    );
  }
}
