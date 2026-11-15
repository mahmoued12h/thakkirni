import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';
import 'quran_content_gateway.dart';
import 'quran_content_sync_service.dart';

/// Offline QCF V2 cache maintained exclusively through Quran Foundation
/// Content Sync. It deliberately does not seed data from ordinary API calls.
class QuranFoundationMushafService {
  QuranFoundationMushafService({
    required this.database,
    required this.gateway,
    required this.contentSync,
  });

  static const mushafId = 1;
  static const _coreFilter = 'quran_core:1';
  static const _mushafFilter = 'mushafs:1';

  final AppDatabase database;
  final QuranContentGateway gateway;
  final QuranContentSyncService contentSync;

  Future<void> syncIfDue() async {
    await syncResource(force: false);
  }

  Future<void> syncResource({bool force = true}) async {
    await contentSync.syncResource(
      resourcesFilter: _coreFilter,
      resourceGroup: 'quran_core',
      resourceId: 1,
      force: force,
      onSnapshot: (snapshot) async {
        final records = _records(snapshot);
        final verses = records.where((row) => _recordType(row) == 'verse').toList();
        final chapters = records.where((row) => _recordType(row) == 'chapter').toList();
        if (verses.length != 6236 || chapters.length != 114) {
          throw FormatException(
            'Quran Foundation quran_core snapshot is incomplete: '
            '${chapters.length} chapters, ${verses.length} verses.',
          );
        }
        await _writeSnapshot('quran_core_1.json', snapshot);
      },
      onMutation: (mutation) async {
        await _applyMutation('quran_core_1.json', mutation);
      },
    );

    await contentSync.syncResource(
      resourcesFilter: _mushafFilter,
      resourceGroup: 'mushafs',
      resourceId: mushafId,
      force: force,
      onSnapshot: (snapshot) async {
        final records = _records(snapshot);
        if (records.isEmpty) {
          throw const FormatException('QCF V2 Mushaf snapshot is empty.');
        }
        // Keep the source payload intact; validate structural page coverage
        // separately when the exact upstream record schema is confirmed.
        await _writeSnapshot('qcf_v2_mushaf_1.json', snapshot);
      },
      onMutation: (mutation) async {
        await _applyMutation('qcf_v2_mushaf_1.json', mutation);
      },
    );
  }

  Future<Map<String, dynamic>?> readCoreSnapshot() =>
      _readSnapshot('quran_core_1.json');

  Future<Map<String, dynamic>?> readMushafSnapshot() =>
      _readSnapshot('qcf_v2_mushaf_1.json');

  Future<String?> snapshotSha256(String fileName) async {
    final file = await _cacheFile(fileName);
    if (!await file.exists()) return null;
    return sha256.convert(await file.readAsBytes()).toString();
  }

  Future<bool> get isInstalled async {
    final core = await readCoreSnapshot();
    final mushaf = await readMushafSnapshot();
    if (core == null || mushaf == null) return false;
    final coreRows = _records(core);
    final verseCount = coreRows.where((row) => _recordType(row) == 'verse').length;
    final chapterCount = coreRows.where((row) => _recordType(row) == 'chapter').length;
    return verseCount == 6236 && chapterCount == 114 && _records(mushaf).isNotEmpty;
  }

  List<Map<String, dynamic>> _records(Map<String, dynamic> snapshot) {
    final raw = snapshot['records'];
    if (raw is! List) {
      throw const FormatException('Content Sync snapshot has no records array.');
    }
    return raw.whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: true);
  }

  String _recordType(Map<String, dynamic> row) =>
      (row['record_type'] ?? row['type'] ?? '').toString();

  String _recordKey(Map<String, dynamic> row) =>
      (row['record_key'] ?? row['id'] ?? '').toString();

  Map<String, dynamic> _recordData(Map<String, dynamic> row) {
    final data = row['data'];
    return data is Map ? Map<String, dynamic>.from(data) : row;
  }

  Future<void> _applyMutation(
    String fileName,
    Map<String, dynamic> mutation,
  ) async {
    final type = mutation['type']?.toString() ?? '';
    if (type == 'RESOURCE_DELETE') {
      final file = await _cacheFile(fileName);
      if (await file.exists()) await file.delete();
      return;
    }
    if (type == 'RESOURCE_UPDATE') return;
    if (type != 'ROW_CREATE' && type != 'ROW_UPDATE' && type != 'ROW_DELETE') {
      return;
    }

    final snapshot = await _readSnapshot(fileName);
    if (snapshot == null) {
      throw StateError('Cannot apply a row mutation before its resource snapshot exists.');
    }
    final records = _records(snapshot);
    final recordType = mutation['record_type']?.toString() ?? '';
    final recordKey = mutation['record_key']?.toString() ?? '';
    if (recordType.isEmpty || recordKey.isEmpty) {
      throw const FormatException('Content Sync row mutation is missing its key.');
    }
    final index = records.indexWhere((row) =>
        _recordType(row) == recordType && _recordKey(row) == recordKey);
    if (type == 'ROW_DELETE') {
      if (index >= 0) records.removeAt(index);
    } else {
      final data = mutation['data'];
      if (data is! Map) {
        throw const FormatException('Content Sync row mutation has no data object.');
      }
      final row = <String, dynamic>{
        'record_type': recordType,
        'record_key': recordKey,
        'data': Map<String, dynamic>.from(data),
      };
      if (index >= 0) {
        records[index] = row;
      } else {
        records.add(row);
      }
    }
    snapshot['records'] = records;
    await _writeSnapshot(fileName, snapshot);
  }

  Future<File> _cacheFile(String fileName) async {
    final directory = await getApplicationSupportDirectory();
    final cache = Directory('${directory.path}/quran_foundation_content_sync');
    if (!await cache.exists()) await cache.create(recursive: true);
    return File('${cache.path}/$fileName');
  }

  Future<void> _writeSnapshot(
    String fileName,
    Map<String, dynamic> snapshot,
  ) async {
    final file = await _cacheFile(fileName);
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(snapshot), flush: true);
    await temporary.rename(file.path);
    final digest = await snapshotSha256(fileName);
    if (digest == null || digest.length != 64) {
      throw StateError('Could not verify the local Quran snapshot hash.');
    }
    await database.into(database.appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(
        key: 'qf_snapshot_sha256:$fileName',
        value: digest,
      ),
    );
  }

  Future<Map<String, dynamic>?> _readSnapshot(String fileName) async {
    final file = await _cacheFile(fileName);
    if (!await file.exists()) return null;
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map) {
      throw FormatException('Invalid local Quran snapshot: $fileName');
    }
    return Map<String, dynamic>.from(decoded);
  }
}
