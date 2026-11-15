import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/quran_mushaf_sync_service.dart';

import '../../../core/database/database_provider.dart';
import '../data/quran_content_gateway.dart';
import '../data/quran_content_sync_service.dart';
import '../data/quran_repository.dart';
import '../data/quran_tafsir_service.dart';

final quranRepositoryProvider = Provider<QuranRepository>((ref) {
  return QuranRepository(ref.watch(appDatabaseProvider));
});

final quranChaptersProvider = StreamProvider((ref) =>
    ref.watch(quranRepositoryProvider).watchChapters());

final quranReadingPositionProvider = StreamProvider((ref) =>
    ref.watch(quranRepositoryProvider).watchReadingPosition());

final quranBookmarksProvider = StreamProvider((ref) =>
    ref.watch(quranRepositoryProvider).watchBookmarks());

/// Set with --dart-define=QURAN_BACKEND_URL=https://your-api.example.com
/// The mobile client must never receive Quran Foundation client secrets.
final quranBackendUrlProvider = Provider<String>((ref) =>
    const String.fromEnvironment('QURAN_BACKEND_URL'));

final quranContentGatewayProvider = Provider<QuranContentGateway?>((ref) {
  final url = ref.watch(quranBackendUrlProvider);
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return null;
  return QuranContentGateway(backendBaseUrl: url);
});

final quranContentSyncServiceProvider = Provider.autoDispose<QuranContentSyncService?>((ref) {
  final gateway = ref.watch(quranContentGatewayProvider);
  if (gateway == null) return null;
  return QuranContentSyncService(
    database: ref.watch(appDatabaseProvider),
    gateway: gateway,
  );
});

final quranTafsirServiceProvider = Provider.autoDispose<QuranTafsirService?>((ref) {
  final gateway = ref.watch(quranContentGatewayProvider);
  if (gateway == null) return null;
  final contentSync = ref.watch(quranContentSyncServiceProvider);
  if (contentSync == null) return null;
  return QuranTafsirService(
    gateway: gateway,
    contentSync: contentSync,
    repository: ref.watch(quranRepositoryProvider),
  );
});

final quranMushafSyncServiceProvider = Provider.autoDispose<QuranMushafSyncService?>((ref) {
  final gateway = ref.watch(quranContentGatewayProvider);
  final contentSync = ref.watch(quranContentSyncServiceProvider);
  if (gateway == null || contentSync == null) return null;
  return QuranMushafSyncService(
    database: ref.watch(appDatabaseProvider),
    gateway: gateway,
    sync: contentSync,
  );
});
