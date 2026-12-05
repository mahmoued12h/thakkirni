// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'core/theme/motion_settings.dart';
import 'core/localization/digits.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/database/database_provider.dart';
import 'core/localization/app_locale_controller.dart';
import 'core/theme/app_palettes.dart';
import 'core/theme/theme_controller.dart';
import 'core/theme/thakkirni_theme.dart';
import 'features/home/presentation/home_shell.dart';
import 'features/prayers/presentation/prayer_alert_startup_refresher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _installDiagnosticErrorScreen();
  runApp(const ProviderScope(child: ThakkirniApp()));
}

class ThakkirniApp extends ConsumerWidget {
  const ThakkirniApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(appLocaleProvider);
    ref.watch(reduceMotionProvider);
    ref.watch(digitStyleProvider); // rebuild the app when the digit style changes
    final palette = paletteFor(ref.watch(appThemeProvider));
    final themeData = ThakkirniTheme.fromPalette(palette);
    return MaterialApp(
      title: 'ذَكِّرْنِي',
      debugShowCheckedModeBanner: false,
      theme: themeData,
      darkTheme: themeData,
      themeMode: ThemeMode.light,
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: palette.isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: palette.isDark ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: palette.nav,
          systemNavigationBarIconBrightness: palette.isDark ? Brightness.light : Brightness.dark,
        ),
        child: Directionality(
          textDirection: locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        ),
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

/// Debug builds only: the red error screen also shows the top of the stack
/// trace as selectable text, so a screenshot is enough to find the failing
/// widget. Release builds keep Flutter's default (blank) error widget.
void _installDiagnosticErrorScreen() {
  if (!kDebugMode) return;
  ErrorWidget.builder = (FlutterErrorDetails details) {
    final stack = details.stack?.toString().split('\n').take(28).join('\n') ?? '';
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        color: const Color(0xFF8B0000),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: SelectableText(
              '${details.exceptionAsString()}\n\n$stack',
              style: const TextStyle(color: Color(0xFFFFF59D), fontSize: 10, fontFamily: 'monospace'),
            ),
          ),
        ),
      ),
    );
  };
}
