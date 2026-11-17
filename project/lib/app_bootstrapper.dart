import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/widgets/thakkirni_logo.dart';
import '../../athkar/data/athkar_content_seed.dart';
import '../../quran/data/quran_repository.dart';
import '../presentation/home_shell.dart';

/// Performs idempotent offline content installation before the home UI opens.
/// Quran integrity checks are retained; this does not approve an unreviewed
/// source or expose it as the publishable Mushaf.
class AppBootstrapper extends ConsumerStatefulWidget {
  const AppBootstrapper({super.key});

  @override
  ConsumerState<AppBootstrapper> createState() => _AppBootstrapperState();
}

class _AppBootstrapperState extends ConsumerState<AppBootstrapper> {
  late Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = _initialize();
  }

  Future<void> _initialize() async {
    final database = ref.read(appDatabaseProvider);
    await AthkarContentSeed.install(database);
    await QuranRepository(database).ensureBundledTanzilQuranInstalled();
  }

  void _retry() {
    setState(() => _initialization = _initialize());
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done && !snapshot.hasError) {
          return const HomeShell();
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ThakkirniLogo(size: 82),
                    const SizedBox(height: 20),
                    const Text('تعذر تجهيز المحتوى المحلي', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    const Text(
                      'لم يتم تعديل أو اعتماد أي نص ديني تلقائيًا. أعد المحاولة للتحقق من ملفات المحتوى المثبتة.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(onPressed: _retry, icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
                  ],
                ),
              ),
            ),
          );
        }
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ThakkirniLogo(size: 92),
                const SizedBox(height: 18),
                const Text('ذَكِّرْنِي', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text('نجهّز مكتبتك للذكر والقراءة'),
                const SizedBox(height: 18),
                const SizedBox(width: 160, child: LinearProgressIndicator()),
              ],
            ),
          ),
        );
      },
    );
  }
}
