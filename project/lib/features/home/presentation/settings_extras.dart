// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/native/native_bridge.dart';
import '../../../core/theme/backdrop.dart';
import '../../widget/home_widget_sync.dart';
import 'welcome_checkin.dart';

const _repoUrl = 'https://github.com/mahmoued12h/thakkirni';
const _buildSha = String.fromEnvironment('BUILD_SHA', defaultValue: 'dev');

/// A switch stored in shared preferences.
class PrefSwitchTile extends StatefulWidget {
  const PrefSwitchTile({
    super.key,
    required this.prefKey,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    this.defaultValue = true,
    this.onChanged,
  });
  final String prefKey;
  final String titleAr, titleEn, subtitleAr, subtitleEn;
  final bool defaultValue;
  final Future<void> Function(bool value)? onChanged;

  @override
  State<PrefSwitchTile> createState() => _PrefSwitchTileState();
}

class _PrefSwitchTileState extends State<PrefSwitchTile> {
  late bool _value = widget.defaultValue;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _value = p.getBool(widget.prefKey) ?? widget.defaultValue);
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => SwitchListTile(
        title: Text(appText(context, widget.titleAr, widget.titleEn)),
        subtitle: Text(appText(context, widget.subtitleAr, widget.subtitleEn)),
        value: _value,
        onChanged: (v) async {
          setState(() => _value = v);
          try {
            await (await SharedPreferences.getInstance()).setBool(widget.prefKey, v);
          } catch (_) {}
          await widget.onChanged?.call(v);
        },
      );
}

class BackdropPickerCard extends ConsumerWidget {
  const BackdropPickerCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(backdropProvider);
    final intensity = ref.watch(backdropIntensityProvider);
    final arabic = AppStrings.of(context).isArabic;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(appText(context, 'خلفية التطبيق', 'App background'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(appText(context, 'مرسومة بالكود بألوان المظهر المختار، ولا تزيد حجم التطبيق.', 'Drawn in code with the chosen theme colors; adds nothing to the app size.'),
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: [
            for (final s in backdropStyles)
              ChoiceChip(
                label: Text(arabic ? s.$2 : s.$3),
                selected: current == s.$1,
                onSelected: (_) => ref.read(backdropProvider.notifier).select(s.$1),
              ),
          ]),
          const SizedBox(height: 10),
          Text(appText(context, 'قوة النقش', 'Pattern strength'), style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(spacing: 8, children: [
            for (final s in backdropIntensities)
              ChoiceChip(
                label: Text(arabic ? s.$2 : s.$3),
                selected: intensity == s.$1,
                onSelected: (_) => ref.read(backdropIntensityProvider.notifier).select(s.$1),
              ),
          ]),
        ]),
      ),
    );
  }
}

class WidgetSettingsCard extends ConsumerStatefulWidget {
  const WidgetSettingsCard({super.key});
  @override
  ConsumerState<WidgetSettingsCard> createState() => _WidgetSettingsCardState();
}

class _WidgetSettingsCardState extends ConsumerState<WidgetSettingsCard> {
  bool _ayah = true, _hadith = true, _sunnah = true;
  int _minutes = 30, _sp = 17;

  static const _slots = [15, 30, 60, 180, 720];
  static const _sizes = [(14, 'صغير', 'Small'), (17, 'متوسط', 'Medium'), (21, 'كبير', 'Large')];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _ayah = p.getBool(widgetShowAyahKey) ?? true;
        _hadith = p.getBool(widgetShowHadithKey) ?? true;
        _sunnah = p.getBool(widgetShowSunnahKey) ?? true;
        _minutes = p.getInt(widgetSlotMinutesKey) ?? 30;
        _sp = p.getInt(widgetTextSpKey) ?? 17;
      });
    }).catchError((_) {});
  }

  Future<void> _apply({bool? ayah, bool? hadith, bool? sunnah, int? minutes, int? sp}) async {
    setState(() {
      _ayah = ayah ?? _ayah;
      _hadith = hadith ?? _hadith;
      _sunnah = sunnah ?? _sunnah;
      _minutes = minutes ?? _minutes;
      _sp = sp ?? _sp;
    });
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(widgetShowAyahKey, _ayah);
      await p.setBool(widgetShowHadithKey, _hadith);
      await p.setBool(widgetShowSunnahKey, _sunnah);
      await p.setInt(widgetSlotMinutesKey, _minutes);
      await p.setInt(widgetTextSpKey, _sp);
      await syncHomeWidgetContent(ref.read(appDatabaseProvider));
    } catch (_) {}
    await NativeBridge.refreshHomeWidget();
  }

  String _slotLabel(BuildContext context, int m) {
    if (m < 60) return appText(context, '$m دقيقة', '$m min');
    final h = m ~/ 60;
    return appText(context, '$h ساعة', '$h h');
  }

  @override
  Widget build(BuildContext context) {
    final arabic = AppStrings.of(context).isArabic;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(appText(context, 'إعدادات ويدجت الشاشة الرئيسية', 'Home-screen widget settings'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(appText(context, 'يعمل بعد إضافة الويدجت من شاشة هاتفك الرئيسية.', 'Applies once you add the widget from your phone home screen.'),
              style: Theme.of(context).textTheme.bodySmall),
          CheckboxListTile(contentPadding: EdgeInsets.zero, value: _ayah, onChanged: (v) => _apply(ayah: v ?? true), title: Text(appText(context, 'آيات', 'Verses'))),
          CheckboxListTile(contentPadding: EdgeInsets.zero, value: _hadith, onChanged: (v) => _apply(hadith: v ?? true), title: Text(appText(context, 'أحاديث', 'Hadith'))),
          CheckboxListTile(contentPadding: EdgeInsets.zero, value: _sunnah, onChanged: (v) => _apply(sunnah: v ?? true), title: Text(appText(context, 'سنن وآداب', 'Sunnah and manners'))),
          const SizedBox(height: 6),
          Text(appText(context, 'تغيير النص كل', 'Change text every')),
          Wrap(spacing: 8, children: [
            for (final m in _slots)
              ChoiceChip(label: Text(_slotLabel(context, m)), selected: _minutes == m, onSelected: (_) => _apply(minutes: m)),
          ]),
          const SizedBox(height: 8),
          Text(appText(context, 'حجم الخط', 'Text size')),
          Wrap(spacing: 8, children: [
            for (final s in _sizes)
              ChoiceChip(label: Text(arabic ? s.$2 : s.$3), selected: _sp == s.$1, onSelected: (_) => _apply(sp: s.$1)),
          ]),
        ]),
      ),
    );
  }
}

/// Name, licence, authorship and the derivative notice.
class AboutCard extends StatelessWidget {
  const AboutCard({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(appText(context, 'عن ذَكِّرْنِي', 'About Thakkirni'), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('${appText(context, 'الإصدار', 'Build')}: $_buildSha', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 6),
          Text('© 2026 Mahmoued mohamed Ibrahim hamada (محمود محمد ابراهيم حماده)', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 6),
          Text(
            appText(
              context,
              'برنامج حر مرخّص بموجب GPL-3.0-or-later، ويأتي بلا أي ضمان. المواد الخارجية (خطوط ومصادر وتسجيلات) لها تراخيصها الخاصة في صفحة المصادر.',
              'Free software under GPL-3.0-or-later, with no warranty. Third-party material (fonts, data, recordings) keeps its own licence; see the sources page.',
            ),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          Text(
            appText(
              context,
              'عند نشر نسخة معدّلة يجب إبقاء إشعار حقوق المؤلف الأصلي، وتوضيح أنها معدّلة، وإتاحة شيفرتها بنفس الترخيص.',
              'A modified version must keep the original copyright notice, say it is modified, and share its source under the same licence.',
            ),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => launchUrl(Uri.parse(_repoUrl), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.code_rounded),
            label: const Text('github.com/mahmoued12h/thakkirni'),
          ),
        ]),
      ),
    );
  }
}

/// All the extra settings in one block, added to the settings screen.
class SettingsExtras extends StatelessWidget {
  const SettingsExtras({super.key});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 20),
        const BackdropPickerCard(),
        const SizedBox(height: 8),
        Card(
          child: Column(children: [
            PrefSwitchTile(
              prefKey: keepAwakePreferenceKey,
              titleAr: 'إبقاء الشاشة مضاءة',
              titleEn: 'Keep screen on',
              subtitleAr: 'أثناء قراءة المصحف وفي المسبحة فقط. لا شيء يعمل والشاشة مطفأة.',
              subtitleEn: 'Only while the Mushaf or Tasbih is open. Nothing runs while the screen is off.',
            ),
            const Divider(height: 1),
            const PrefSwitchTile(
              prefKey: welcomeCheckinEnabledKey,
              titleAr: 'ترحيب يومي',
              titleEn: 'Daily welcome',
              subtitleAr: 'رسالة قصيرة أول مرة تفتح فيها التطبيق كل يوم، واختيارك يبقى على جهازك.',
              subtitleEn: 'A short hello the first time you open the app each day; your answer stays on this device.',
            ),
          ]),
        ),
        const SizedBox(height: 8),
        const WidgetSettingsCard(),
        const SizedBox(height: 8),
        const AboutCard(),
      ]);
}
