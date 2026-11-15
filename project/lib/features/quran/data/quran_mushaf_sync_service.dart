import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'dart:convert';

import '../../../core/database/app_database.dart';
import 'quran_content_sync_service.dart';

class QuranMushafSyncService {
  QuranMushafSyncService({required this.database, required this.sync});

  final AppDatabase database;
  final QuranContentSyncService sync;

  static const _resources = <({String group, int id})>[
    (group: 'quran_core', id: 1),
    (group: 'mushafs', id: 1),
  ];

  Future<void> syncIfDue() async {
    for (final resource in _resources) {
      await _syncResource(resource.group, resource.id, force: false);
    }
  }

  Future<void> syncNow() async {
    for (final resource in _resources) {
      await _syncResource(resource.group, resource.id, force: true);
    }
  }

  Future<void> _syncResource(String group, int id, {required bool force}) async {
    var resourceDeleted = false;
    final filter = '$group:$id';
    await sync.syncResource(
      resourcesFilter: filter,
      resourceGroup: group,
      resourceId: id,
      force: force,
      onSnapshot: (snapshot) async {
        if (snapshot['resource_group']?.toString() != group ||
            (snapshot['resource_id'] as num?)?.toInt() != id) {
          throw const FormatException('Quran Foundation returned a snapshot for a different resource.');
        }
        final records = snapshot['records'];
        if (records is! List) throw const FormatException('Quran Foundation snapshot has no records array.');
        final normalized = records.whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row)).toList(growable: false);
        _validateSnapshot(group, normalized);
        await database.replaceQfResourceSnapshot(group: group, resourceId: id, records: normalized);
      },
      onMutation: (mutation) async {
        if (mutation['type'] == 'RESOURCE_DELETE') resourceDeleted = true;
        await database.applyQfResourceMutation(mutation);
      },
      onComplete: () async {
        final finalRecords = await database.getQfResourceRecords(group, id);
        if (finalRecords.isEmpty && resourceDeleted) return;
        _validateSnapshot(group, finalRecords);
        await _writeAudit(group, id, finalRecords);
      },
    );
  }

  void _validateSnapshot(String group, List<Map<String, dynamic>> records) {
    if (records.isEmpty) throw FormatException('The $group snapshot is empty; refusing to replace local data.');
    final keys = <String>{};
    for (final row in records) {
      final type = row['record_type']?.toString();
      final key = row['id']?.toString();
      if (type == null || key == null || !keys.add('$type:$key')) {
        throw FormatException('The $group snapshot contains a missing or duplicate record key.');
      }
    }
    if (group == 'quran_core') {
      final verses = records.where((row) => row['record_type'] == 'verse').toList();
      final words = records.where((row) => row['record_type'] == 'word').toList();
      final chapters = records.where((row) => row['record_type'] == 'chapter').toList();
      if (verses.length != 6236 || chapters.length != 114 || words.length != 83665) {
        throw FormatException('Quran core snapshot count mismatch: ${chapters.length} chapters, ${verses.length} verses, ${words.length} words.');
      }
      for (var i = 0; i < verses.length; i++) {
        if (verses[i]['verse_index'] is! num || (verses[i]['text_uthmani']?.toString().trim().isEmpty ?? true)) {
          throw const FormatException('Quran core contains a verse without ordered index or Uthmani text.');
        }
      }
    } else if (group == 'mushafs') {
      final pages = records.where((row) => row['record_type'] == 'mushaf_page').toList();
      final mushafs = records.where((row) => row['record_type'] == 'mushaf').toList();
      if (pages.length != 604 || mushafs.length != 1 || mushafs.single['pages_count'] != 604 || mushafs.single['name'] != 'QCF V2') {
        throw FormatException('QCF V2 snapshot count mismatch: ${pages.length} pages; expected 604.');
      }
    }
  }

  Future<void> _writeAudit(String group, int id, List<Map<String, dynamic>> records) async {
    final canonical = records.map((row) => jsonEncode(row)).toList()..sort();
    final digest = sha256.convert(utf8.encode(canonical.join('\n'))).toString();
    final now = DateTime.now().toUtc();
    await database.into(database.contentSourceRegistry).insertOnConflictUpdate(
      ContentSourceRegistryCompanion.insert(
        sourceId: 'quran-foundation-$group-$id',
        contentType: group == 'quran_core' ? 'quran_text' : 'mushaf_layout',
        publisher: 'Quran Foundation',
        edition: group == 'quran_core' ? 'Canonical Quran Core v4 · resource 1' : 'QCF V2 · Mushaf ID 1 · 604-page Madinah layout',
        license: 'Quran Foundation Content Sync managed copy; storage, synchronization and attribution subject to current Developer Terms.',
        sourceUrl: 'https://api-docs.quran.foundation/docs/tutorials/content-sync/getting-started/',
        sha256: digest,
        verificationStatus: 'content_sync_managed_pending_edition_review',
        retrievedAt: now,
        verifiedAt: const Value(null),
        reviewer: const Value(null),
        notes: Value('Records: ${records.length}. Synced through Content Sync. Hash is a local integrity fingerprint, not a publisher signature.'),
      ),
    );
  }
}
