import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/database/database_provider.dart';
import 'core/localization/app_locale_controller.dart';
import 'core/theme/thakkirni_theme.dart';
import 'features/home/presentation/home_shell.dart';
import 'features/prayers/presentation/prayer_alert_startup_refresher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: ThakkirniApp()));
}

class ThakkirniApp extends ConsumerWidget {
  const ThakkirniApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(appLocaleProvider);
    return MaterialApp(
      title: 'ذَكِّرْنِي',
      debugShowCheckedModeBanner: false,
      theme: ThakkirniTheme.light,
      darkTheme: ThakkirniTheme.dark,
      themeMode: ThemeMode.system,
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => Directionality(
        textDirection: locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const _ContentBootstrapGate(),
    );
  }
}

class _ContentBootstrapGate extends ConsumerWidget {
  const _ContentBootstrapGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bootstrap = ref.watch(appContentBootstrapProvider);
    return bootstrap.when(
      data: (_) => const PrayerAlertStartupRefresher(child: HomeShell()),
      loading: () => const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 18),
              Text('جارٍ تجهيز المصحف والأذكار والأحاديث للمراجعة…'),
            ],
          ),
        ),
      ),
      error: (error, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 42),
                const SizedBox(height: 12),
                const Text(
                  'تعذر تجهيز المحتوى المحلي. لم يتم اعتماد أي محتوى تلقائيًا.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(appContentBootstrapProvider),
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
