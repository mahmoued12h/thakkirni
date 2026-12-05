// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/fasting_reminder_service.dart';
import 'adhan_background_guide.dart';

final fastingReminderServiceProvider = Provider<FastingReminderService>(
  (ref) => FastingReminderService(),
);

class FastingReminderCard extends ConsumerStatefulWidget {
  const FastingReminderCard({super.key});
  @override
  ConsumerState<FastingReminderCard> createState() =>
      _FastingReminderCardState();
}

class _FastingReminderCardState extends ConsumerState<FastingReminderCard> {
  bool _weekly = false, _white = false, _occasions = false, _loading = true, _saving = false;
  String? _note;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final service = ref.read(fastingReminderServiceProvider);
    try {
      await service.initialize();
      _weekly = await service.mondayThursdayEnabled();
      _white = await service.whiteDaysEnabled();
      _occasions = await service.occasionsEnabled();
      _note = await service.lastScheduledNote();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تهيئة تذكيرات الصيام.')),
        );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save({bool? weekly, bool? white, bool? occasions}) async {
    final oldWeekly = _weekly, oldWhite = _white, oldOccasions = _occasions;
    setState(() {
      if (weekly != null) _weekly = weekly;
      if (white != null) _white = white;
      if (occasions != null) _occasions = occasions;
      _saving = true;
    });
    try {
      final service = ref.read(fastingReminderServiceProvider);
      if (weekly != null) await service.setMondayThursdayEnabled(weekly);
      if (white != null) await service.setWhiteDaysEnabled(white);
      if (occasions != null) await service.setOccasionsEnabled(occasions);
      _note = await service.lastScheduledNote();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        setState(() {
          _weekly = oldWeekly;
          _white = oldWhite;
          _occasions = oldOccasions;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر حفظ إعدادات تذكير الصيام.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.event_available_outlined, color: colors.primary),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'التذكير بصيام النوافل',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                if (_saving)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'اختر الأيام التي تريد تذكيرك بها مساء اليوم السابق.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (_loading)
              const LinearProgressIndicator()
            else ...[
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _weekly,
                onChanged: _saving ? null : (v) => _save(weekly: v),
                title: const Text('الاثنين والخميس'),
                subtitle: const Text('تذكير أسبوعي الساعة ٨ مساءً'),
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _white,
                onChanged: _saving ? null : (v) => _save(white: v),
                title: const Text('الأيام البيض (١٣ و١٤ و١٥)'),
                subtitle: const Text(
                  'الحساب هجري تقريبي وقد يختلف عن إعلان الرؤية المحلية.',
                ),
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _occasions,
                onChanged: _saving ? null : (v) => _save(occasions: v),
                title: const Text('يوم عرفة وعاشوراء'),
                subtitle: const Text(
                  'تذكير مساء اليوم السابق، بالحساب الهجري التقريبي.',
                ),
              ),
              if (_note != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(_note!, style: Theme.of(context).textTheme.bodySmall),
                ),
              const AdhanBackgroundGuide(),
            ],
          ],
        ),
      ),
    );
  }
}
