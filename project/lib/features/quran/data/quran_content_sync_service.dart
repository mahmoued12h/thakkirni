import 'package:dio/dio.dart';

import '../../../core/database/app_database.dart';
import 'quran_content_gateway.dart';

typedef ContentSyncSnapshotHandler = Future<void> Function(Map<String, dynamic> snapshot);
typedef ContentSyncMutationHandler = Future<void> Function(Map<String, dynamic> mutation);
typedef ContentSyncCompletionHandler = Future<void> Function();

/// Implements Quran Foundation's supported offline-content synchronization
/// protocol. A sync token is committed only after every page and snapshot has
/// been successfully applied by the caller.
class QuranContentSyncService {
  QuranContentSyncService({required this.database, required this.gateway});

  final AppDatabase database;
  final QuranContentGateway gateway;

  Future<bool> syncResource({
    required String resourcesFilter,
    required String resourceGroup,
    required int resourceId,
    required ContentSyncSnapshotHandler onSnapshot,
    required ContentSyncMutationHandler onMutation,
    ContentSyncCompletionHandler? onComplete,
    bool force = true,
  }) async {
    final environment = Uri.tryParse(gateway.backendBaseUrl)?.authority ?? 'unknown-environment';
    final stateKey = 'qf_content_sync:$environment:$resourcesFilter';
    final tokenKey = '$stateKey:token';
    final lastSyncKey = '$stateKey:last_sync_utc';
    final storedToken = await _readSetting(tokenKey);
    final lastSyncText = await _readSetting(lastSyncKey);
    final lastSync = DateTime.tryParse(lastSyncText ?? '');
    if (!force && lastSync != null &&
        DateTime.now().toUtc().difference(lastSync) < const Duration(days: 7)) {
      return false;
    }

    Future<String> run({required bool bootstrap, String? token}) async {
      String? nextPageUrl;
      String? finalToken;
      var pages = 0;
      var sawSnapshot = false;
      do {
        pages++;
        if (pages > 1000) throw StateError('Content Sync exceeded the safety page limit.');
        final page = await gateway.fetchContentSync(
          resources: nextPageUrl == null ? resourcesFilter : '',
          bootstrap: bootstrap && nextPageUrl == null,
          syncToken: nextPageUrl == null ? token : null,
          nextPageUrl: nextPageUrl,
          perPage: 100,
        );
        final mutations = page['mutations'];
        if (mutations is! List) {
          throw const FormatException('Content Sync page has no mutations array.');
        }
        for (final rawMutation in mutations) {
          if (rawMutation is! Map) continue;
          final mutation = Map<String, dynamic>.from(rawMutation);
          final type = mutation['type']?.toString() ?? '';
          final group = mutation['resource_group']?.toString();
          final id = (mutation['resource_id'] as num?)?.toInt();
          if (group != resourceGroup || id != resourceId) continue;
          if (type == 'RESOURCE_CREATE' || type == 'RESOURCE_INVALIDATE') {
            sawSnapshot = true;
            try {
              final snapshotUrl = mutation['snapshot_url']?.toString();
              if (snapshotUrl == null || snapshotUrl.isEmpty) {
                throw const FormatException('Content Sync resource change has no snapshot_url.');
              }
              final snapshot = await gateway.fetchContentSnapshot(snapshotUrl: snapshotUrl);
              await onSnapshot(snapshot);
            } catch (error) {
              if (!_isSnapshotNotFound(error)) rethrow;
              await onMutation({
                'type': 'RESOURCE_DELETE',
                'resource_group': resourceGroup,
                'resource_id': resourceId,
              });
            }
          } else {
            await onMutation(mutation);
          }
        }
        final hasMore = page['has_more'] == true;
        final nextUrl = page['next_page_url']?.toString();
        finalToken = page['next_sync_token']?.toString();
        if (hasMore) {
          if (nextUrl == null || nextUrl.isEmpty) {
            throw const FormatException('Content Sync marked has_more without next_page_url.');
          }
          nextPageUrl = nextUrl;
        } else {
          nextPageUrl = null;
        }
      } while (nextPageUrl != null);

      if (bootstrap && !sawSnapshot) {
        throw const FormatException('Content Sync bootstrap did not include a public resource snapshot.');
      }
      if (finalToken == null || finalToken.isEmpty) {
        throw const FormatException('Content Sync final page did not return next_sync_token.');
      }
      return finalToken;
    }

    String newToken;
    try {
      newToken = await run(bootstrap: storedToken == null, token: storedToken);
    } catch (error) {
      if (storedToken == null || !_requiresBootstrap(error)) rethrow;
      await _deleteSetting(tokenKey);
      newToken = await run(bootstrap: true);
    }

    // Finalize derived integrity metadata before committing the checkpoint.
    await onComplete?.call();
    // Commit checkpoint only after all data callbacks completed successfully.
    await _writeSetting(tokenKey, newToken);
    await _writeSetting(lastSyncKey, DateTime.now().toUtc().toIso8601String());
    return true;
  }

  Future<void> resetResource(String resourcesFilter) async {
    final environment = Uri.tryParse(gateway.backendBaseUrl)?.authority ?? 'unknown-environment';
    final stateKey = 'qf_content_sync:$environment:$resourcesFilter';
    await _deleteSetting('$stateKey:token');
    await _deleteSetting('$stateKey:last_sync_utc');
  }

  Future<bool> isDue(String resourcesFilter) async {
    final environment = Uri.tryParse(gateway.backendBaseUrl)?.authority ?? 'unknown-environment';
    final value = await _readSetting('qf_content_sync:$environment:$resourcesFilter:last_sync_utc');
    final lastSync = DateTime.tryParse(value ?? '');
    return lastSync == null ||
        DateTime.now().toUtc().difference(lastSync) >= const Duration(days: 7);
  }

  Future<String?> _readSetting(String key) async {
    final row = await (database.select(database.appSettings)
          ..where((setting) => setting.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> _writeSetting(String key, String value) async {
    await database.into(database.appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(key: key, value: value),
    );
  }

  Future<void> _deleteSetting(String key) async {
    await (database.delete(database.appSettings)..where((setting) => setting.key.equals(key))).go();
  }

  bool _isSnapshotNotFound(Object error) {
    if (error is DioException) {
      if (error.response?.statusCode == 404) return true;
      final data = error.response?.data;
      if (data is Map && data['error'] is Map) {
        return (data['error'] as Map)['code'] == 'snapshot_not_found';
      }
    }
    return false;
  }

  bool _requiresBootstrap(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['error'] is Map) {
        return (data['error'] as Map)['code'] == 'resync_required';
      }
      return error.response?.statusCode == 410;
    }
    return false;
  }
}
