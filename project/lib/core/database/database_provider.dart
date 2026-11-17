import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_database.dart';
import '../../features/athkar/data/athkar_content_seed.dart';
import '../../features/quran/data/quran_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

/// One deterministic, idempotent first-run installation for bundled review data.
final appContentBootstrapProvider = FutureProvider<void>((ref) async {
  final database = ref.watch(appDatabaseProvider);
  await AthkarContentSeed.install(database);
  await AthkarContentSeed.installSahihMuslimReviewData(database);
  await QuranRepository(database).installBundledTanzilQuran();
});
