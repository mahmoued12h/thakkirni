// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';

import '../../core/localization/app_strings.dart';
import '../../core/localization/digits.dart';
import 'zakat_logic.dart';

/// Offline zakat estimate. The user enters every figure, including the nisab;
/// nothing is fetched or sent anywhere. It is not a fatwa tool.
class ZakatScreen extends StatefulWidget {
  const ZakatScreen({super.key});

  @override
  State<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends State<ZakatScreen> {
  final _c = <String, TextEditingController>{
    for (final k in ['cash', 'gold', 'goldPrice', 'silver', 'silverPrice', 'trade', 'owedToMe', 'iOwe', 'nisab']) k: TextEditingController(),
  };
  ZakatResult? _result;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(String k) {
    final raw = _c[k]!.text.trim().replaceAll(',', '.');
    // Accept Arabic-Indic digits too.
    final western = raw.replaceAllMapped(RegExp('[٠-٩]'), (m) => (m[0]!.codeUnitAt(0) - 0x0660).toString());
    return double.tryParse(western) ?? 0;
  }

  void _calc() {
    setState(() {
      _result = computeZakat(ZakatInput(
        cash: _v('cash'),
        goldGrams: _v('gold'),
        goldPricePerGram: _v('goldPrice'),
        silverGrams: _v('silver'),
        silverPricePerGram: _v('silverPrice'),
        tradeGoods: _v('trade'),
        debtsOwedToMe: _v('owedToMe'),
        debtsIOwe: _v('iOwe'),
        nisab: _v('nisab'),
      ));
    });
  }

  Widget _field(String k, String ar, String en) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: _c[k],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: appText(context, ar, en), border: const OutlineInputBorder()),
        ),
      );

  String _fmt(double v) => localizeDigits(v.toStringAsFixed(2), arabicLocale: Localizations.localeOf(context).languageCode == 'ar');

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'حاسبة الزكاة', 'Zakat calculator'))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            appText(
              context,
              'أدخل أرقامك بنفسك بعملتك. التطبيق لا يجلب أسعارًا ولا يرسل شيئًا، والحساب على جهازك فقط.',
              'Enter your own figures in your own currency. The app fetches no prices and sends nothing; everything stays on your device.',
            ),
          ),
          const SizedBox(height: 14),
          _field('nisab', 'قيمة النصاب بعملتك (من جهة موثوقة اليوم)', 'Nisab value in your currency (from a trusted source today)'),
          _field('cash', 'النقد والحسابات', 'Cash and bank balances'),
          _field('gold', 'الذهب (جرام)', 'Gold (grams)'),
          _field('goldPrice', 'سعر جرام الذهب', 'Gold price per gram'),
          _field('silver', 'الفضة (جرام)', 'Silver (grams)'),
          _field('silverPrice', 'سعر جرام الفضة', 'Silver price per gram'),
          _field('trade', 'عروض التجارة', 'Trade goods'),
          _field('owedToMe', 'ديون مرجوّة السداد لك', 'Debts owed to you that you expect back'),
          _field('iOwe', 'ديون عليك حالّة', 'Debts you owe that are due now'),
          FilledButton(onPressed: _calc, child: Text(appText(context, 'احسب', 'Calculate'))),
          if (r != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appText(context, 'صافي المال: ${_fmt(r.total)}', 'Net wealth: ${_fmt(r.total)}')),
                    const SizedBox(height: 6),
                    Text(
                      r.reachedNisab
                          ? appText(context, 'بلغ النصاب. المقدار المقدّر (٢٫٥٪): ${_fmt(r.due)}', 'Nisab reached. Estimated amount (2.5%): ${_fmt(r.due)}')
                          : appText(context, 'لم يبلغ النصاب بحسب الرقم الذي أدخلته (أو لم تدخل النصاب).', 'Below the nisab you entered (or no nisab entered).'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            appText(
              context,
              'تنبيه: هذه أداة تقديرية وليست فتوى. تحقق من مرور الحول الهجري ومن تفاصيل حالتك مع من تثق به من أهل العلم.',
              'Note: this is an estimate, not a fatwa. Check that a full lunar year has passed and ask a scholar you trust about your case.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
