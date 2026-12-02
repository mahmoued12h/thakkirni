// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE

import '../../../core/database/app_database.dart';
import '../domain/quran_tafsir_resource.dart';
import 'quran_content_gateway.dart';
import 'quran_content_sync_service.dart';
import 'quran_repository.dart';

class QuranTafsirService {
  const QuranTafsirService({
    required this.gateway,
    required this.contentSync,
    required this.repository,
  });

  final QuranContentGateway gateway;
  final QuranContentSyncService contentSync;
  final QuranRepository repository;

  Future<List<QuranTafsirResource>> getArabicResources() async {
    // This catalogue request is used for online discovery only. Tafsir content
    // stored for offline use is obtained exclusively through Content Sync.
    final payload = await gateway.fetchTafsirResources(language: 'ar');
    final rows = payload['tafsirs'];
    if (rows is! List) throw const FormatException('Invalid tafsir resource list.');
    return rows
        .whereType<Map>()
        .map((row) => QuranTafsirResource.fromJson(Map<String, dynamic>.from(row)))
        .where((resource) => resource.languageName.toLowerCase().contains('arabic') ||
            resource.languageName == 'العربية' || resource.languageName == 'ar')
        .toList(growable: false);
  }

  Future<void> syncResource(QuranTafsirResource resource) async {
    final previousId = int.tryParse(await _readSetting('quran_tafsir_selected_id') ?? '');
    final filter = 'tafsirs:${resource.id}';
    var resourceDeleted = false;
    await contentSync.syncResource(
      resourcesFilter: filter,
      resourceGroup: 'tafsirs',
      resourceId: resource.id,
      onSnapshot: (snapshot) async {
        final records = snapshot['records'];
        if (records is! List) throw const FormatException('Tafsir snapshot has no records array.');
        await repository.replaceSyncedTafsirResource(
          resourceId: resource.id,
          resourceName: resource.name,
          records: records.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList(),
        );
      },
      onMutation: (mutation) async {
        final type = mutation['type']?.toString() ?? '';
        if (type == 'RESOURCE_DELETE') {
          resourceDeleted = true;
          await repository.removeSyncedTafsirResource(resource.id);
          await _deleteSetting('quran_tafsir_selected_id');
          await _deleteSetting('quran_tafsir_selected_name');
          await _deleteSetting('quran_tafsir_selected_environment');
        } else if (type == 'ROW_CREATE' || type == 'ROW_UPDATE') {
          if (mutation['record_type']?.toString() != 'tafsir') return;
          final data = mutation['data'];
          if (data is Map) {
            await repository.upsertSyncedTafsirRow(
              resourceId: resource.id,
              resourceName: resource.name,
              row: Map<String, dynamic>.from(data),
            );
          }
        } else if (type == 'ROW_DELETE' && mutation['record_type']?.toString() == 'tafsir') {
          final recordKey = mutation['record_key']?.toString();
          if (recordKey != null) {
            await repository.deleteSyncedTafsirRow(resourceId: resource.id, recordKey: recordKey);
          }
        }
      },
      force: true,
    );
    if (previousId != null && previousId != resource.id) {
      await repository.removeSyncedTafsirResource(previousId);
      await contentSync.resetResource('tafsirs:$previousId');
    }
    if (!resourceDeleted) {
      await _writeSetting('quran_tafsir_selected_id', '${resource.id}');
      await _writeSetting('quran_tafsir_selected_name', resource.name);
      await _writeSetting('quran_tafsir_selected_environment', Uri.parse(gateway.backendBaseUrl).authority);
    }
  }

  /// Called when the reader opens. If a selected tafsir has not been synced in
  /// the last seven days, it applies the upstream Content Sync changes.
  Future<void> syncSelectedIfDue() async {
    final id = int.tryParse(await _readSetting('quran_tafsir_selected_id') ?? '');
    final name = await _readSetting('quran_tafsir_selected_name');
    final environment = await _readSetting('quran_tafsir_selected_environment');
    if (id == null || name == null || name.isEmpty ||
        environment != Uri.parse(gateway.backendBaseUrl).authority) return;
    await contentSync.syncResource(
      resourcesFilter: 'tafsirs:$id',
      resourceGroup: 'tafsirs',
      resourceId: id,
      onSnapshot: (snapshot) async {
        final records = snapshot['records'];
        if (records is! List) throw const FormatException('Tafsir snapshot has no records array.');
        await repository.replaceSyncedTafsirResource(
          resourceId: id,
          resourceName: name,
          records: records.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList(),
        );
      },
      onMutation: (mutation) async {
        final type = mutation['type']?.toString() ?? '';
        if (type == 'RESOURCE_DELETE') {
          await repository.removeSyncedTafsirResource(id);
          await _deleteSetting('quran_tafsir_selected_id');
          await _deleteSetting('quran_tafsir_selected_name');
          await _deleteSetting('quran_tafsir_selected_environment');
        } else if ((type == 'ROW_CREATE' || type == 'ROW_UPDATE') &&
            mutation['record_type']?.toString() == 'tafsir') {
          final data = mutation['data'];
          if (data is Map) {
            await repository.upsertSyncedTafsirRow(
              resourceId: id,
              resourceName: name,
              row: Map<String, dynamic>.from(data),
            );
          }
        } else if (type == 'ROW_DELETE' && mutation['record_type']?.toString() == 'tafsir') {
          final recordKey = mutation['record_key']?.toString();
          if (recordKey != null) await repository.deleteSyncedTafsirRow(resourceId: id, recordKey: recordKey);
        }
      },
      force: false,
    );
  }

  Future<String?> _readSetting(String key) async {
    final row = await (repository.db.select(repository.db.appSettings)
          ..where((setting) => setting.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> _deleteSetting(String key) async {
    await (repository.db.delete(repository.db.appSettings)
          ..where((setting) => setting.key.equals(key)))
        .go();
  }

  Future<void> _writeSetting(String key, String value) async {
    await repository.db.into(repository.db.appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(key: key, value: value),
    );
  }
}
