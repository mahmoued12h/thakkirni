// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Steps that keep the adhan alive on phones with aggressive battery managers.
/// Honor/MagicOS steps follow Honor's own support pages
/// (https://www.honor.com/global/support/content/en-us00685514/ and
/// https://www.honor.com/global/support/content/en-us00423197/) and the
/// community guide https://dontkillmyapp.com/. Menu names can differ by
/// MagicOS version, so both Arabic and English labels are shown.
class AdhanBackgroundGuide extends StatelessWidget {
  const AdhanBackgroundGuide({super.key});

  Future<void> _requestBatteryExemption(BuildContext context) async {
    try {
      final status = await Permission.ignoreBatteryOptimizations.request();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(status.isGranted ? 'تم استثناء التطبيق من توفير البطارية' : 'لم يُسمح بالاستثناء. افتح إعدادات التطبيق وفعّلها يدويًا.'),
      ));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذّر فتح هذا الإعداد. افتح إعدادات التطبيق.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        leading: const Icon(Icons.battery_saver_rounded),
        title: const Text('الأذان لا يعمل في وقته؟ (هونر وهواوي وغيرهما)'),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'بعض الهواتف توقف التطبيقات في الخلفية فيتأخر الأذان أو لا يصدر. جرّب هذه الخطوات بالترتيب:\n\n'
              '١. الإعدادات ← البطارية ← تشغيل التطبيقات (Settings > Battery > App launch) ← ذَكِّرْنِي: أوقف "إدارة تلقائية" (Manage automatically) ثم فعّل: التشغيل التلقائي (Auto-launch) والتشغيل الثانوي (Secondary launch) والتشغيل في الخلفية (Run in background).\n'
              '٢. الإعدادات ← الإشعارات: اسمح بإشعارات ذَكِّرْنِي مع الشاشة المقفلة واللافتات.\n'
              '٣. استثنِ التطبيق من توفير البطارية (الزر بالأسفل).\n'
              '٤. افتح التطبيقات الأخيرة، واسحب بطاقة ذَكِّرْنِي لأسفل أو اضغط عليها مطولًا واختر "قفل" كي لا تُغلق.\n'
              '٥. بعد إعادة تشغيل الهاتف افتح ذَكِّرْنِي مرة واحدة لتُعاد جدولة الأذان.\n\n'
              'أسماء القوائم قد تختلف حسب إصدار النظام. لا نستطيع التحقق من هاتفك من داخل التطبيق، فجرّب زر "جرّب الأذان بعد 10 ثوانٍ" بعد كل خطوة.',
              style: theme.textTheme.bodySmall?.copyWith(height: 1.7),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
              onPressed: () => openAppSettings(),
              icon: const Icon(Icons.settings_applications_rounded),
              label: const Text('فتح إعدادات التطبيق'),
            ),
            OutlinedButton.icon(
              onPressed: () => _requestBatteryExemption(context),
              icon: const Icon(Icons.battery_charging_full_rounded),
              label: const Text('استثناء من توفير البطارية'),
            ),
          ]),
        ],
      ),
    );
  }
}
