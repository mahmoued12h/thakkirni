// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kOnboardingDoneKey = 'onboarding_v1_done';

class _Card {
  const _Card(this.icon, this.title, this.body, this.goLabel, this.tab);
  final IconData icon;
  final String title;
  final String body;
  final String? goLabel;

  /// Bottom-bar tab to open (0 home, 1 Quran, 2 prayer, 3 athkar, 4 more).
  final int? tab;
}

const _cards = <_Card>[
  _Card(Icons.menu_book_rounded, 'اسمع وافهم الآية',
      'المصحف كامل وبدون إنترنت. دوس على أي آية: تسمعها بصوت القارئ اللي تختاره، وتقرأ تفسيرها، وتحفظ علامة.', 'افتح المصحف', 1),
  _Card(Icons.mosque_rounded, 'الصلاة والأذان والقبلة',
      'المواقيت تُحسب على جهازك. فعّل الأذان من تبويب الصلاة، وعلّم على صلواتك كل يوم، واعرف اتجاه القبلة.', 'افتح الصلاة', 2),
  _Card(Icons.wb_twilight_rounded, 'أذكار وتسبيح',
      'أذكار الصباح والمساء وبعد الصلاة، ومسبحة تحفظ عدّك اليومي وتقدر تعدّل أي ذكر.', 'افتح الأذكار', 3),
  _Card(Icons.local_library_rounded, 'المكتبة وكل حاجة تانية',
      'الأحاديث والأذكار في المكتبة، ووضع رمضان والزكاة والنسخ الاحتياطي كلها في تبويب «المزيد».', 'افتح المزيد', 4),
];

Future<bool> onboardingDone() async => (await SharedPreferences.getInstance()).getBool(kOnboardingDoneKey) ?? false;

/// Shows the first-open cards once. [onGoToTab] opens a bottom-bar tab.
Future<void> showOnboarding(BuildContext context, {required ValueChanged<int> onGoToTab}) async {
  final prefs = await SharedPreferences.getInstance();
  if (!context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => _OnboardingPage(onGoToTab: onGoToTab),
  ));
  await prefs.setBool(kOnboardingDoneKey, true);
}

Future<void> maybeShowOnboarding(BuildContext context, {required ValueChanged<int> onGoToTab}) async {
  if (await onboardingDone()) return;
  if (!context.mounted) return;
  await showOnboarding(context, onGoToTab: onGoToTab);
}

class _OnboardingPage extends StatefulWidget {
  const _OnboardingPage({required this.onGoToTab});
  final ValueChanged<int> onGoToTab;

  @override
  State<_OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<_OnboardingPage> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final last = _page == _cards.length - 1;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    for (final c in _cards)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(c.icon, size: 84, color: theme.colorScheme.primary),
                            const SizedBox(height: 28),
                            Text(c.title, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 14),
                            Text(c.body, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge?.copyWith(height: 1.9)),
                            if (c.goLabel != null && c.tab != null) ...[
                              const SizedBox(height: 18),
                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  widget.onGoToTab(c.tab!);
                                },
                                child: Text(c.goLabel!),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _cards.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? theme.colorScheme.primary : theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (last) {
                        Navigator.of(context).pop();
                      } else {
                        _controller.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
                      }
                    },
                    child: Text(last ? 'ابدأ' : 'التالي'),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('تخطي')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
