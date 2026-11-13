import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../domain/hijri_date.dart';

class HijriCalendarScreen extends StatefulWidget {
  const HijriCalendarScreen({super.key});

  @override
  State<HijriCalendarScreen> createState() => _HijriCalendarScreenState();
}

class _HijriCalendarScreenState extends State<HijriCalendarScreen> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  void _changeDay(int amount) {
    setState(() => _selectedDate = _selectedDate.add(Duration(days: amount)));
  }

  String _digits(String value, bool arabic) {
    if (!arabic) return value;
    const digits = '٠١٢٣٤٥٦٧٨٩';
    return value.replaceAllMapped(RegExp(r'\d'), (m) => digits[int.parse(m[0]!)]);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final arabic = strings.isArabic;
    final hijri = HijriDate.fromGregorian(_selectedDate);
    final gregorian = MaterialLocalizations.of(context).formatFullDate(_selectedDate);
    final hijriLabel = '${_digits(hijri.day.toString(), arabic)} ${hijri.monthName(arabic: arabic)} ${_digits(hijri.year.toString(), arabic)} ${arabic ? 'هـ تقريبًا' : 'AH (approx.)'}';

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text(strings.calendar, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Text(hijriLabel, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(gregorian, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(tooltip: arabic ? 'اليوم السابق' : 'Previous day', onPressed: () => _changeDay(-1), icon: const Icon(Icons.chevron_left)),
                    Text(arabic ? 'التاريخ المحدد' : 'Selected date', style: Theme.of(context).textTheme.titleMedium),
                    IconButton(tooltip: arabic ? 'اليوم التالي' : 'Next day', onPressed: () => _changeDay(1), icon: const Icon(Icons.chevron_right)),
                  ],
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() { final now = DateTime.now(); _selectedDate = DateTime(now.year, now.month, now.day); }),
                  icon: const Icon(Icons.today),
                  label: Text(arabic ? 'العودة إلى اليوم' : 'Back to today'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.info_outline),
              const SizedBox(width: 10),
              Expanded(child: Text(
                arabic
                    ? 'التاريخ الهجري هنا حسابي وتقريبي، وقد يختلف عن التقويم المعتمد في بلدك بيوم أو أكثر. يُرجى الرجوع إلى الجهة الرسمية لتحديد بدايات الشهور والمناسبات الشرعية.'
                    : 'This is an arithmetic estimate and may differ from your country’s official calendar by a day or more. Use your local authority for month beginnings and religious observances.',
              )),
            ]),
          ),
        ),
      ],
    );
  }
}
