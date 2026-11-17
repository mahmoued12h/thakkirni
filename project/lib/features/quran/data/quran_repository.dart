import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../domain/quran_bundle.dart';

class QuranRepository {
  QuranRepository(this.db);
  final AppDatabase db;

  Stream<List<QuranChapter>> watchChapters() =>
      db.select(db.contentSourceRegistry).watch().asyncExpand((sources) {
        final verified = sources.any((source) =>
            source.contentType == 'quran_hafs_uthmani' &&
            source.verificationStatus == 'verified');
        if (!verified) return Stream.value(<QuranChapter>[]);
        return (db.select(db.quranChapters)
              ..orderBy([(t) => OrderingTerm.asc(t.chapterNumber)]))
            .watch();
      });

  /// Read-only access to the checksum-validated bundled text while its
  /// editorial review is pending. The UI must label this as a review preview.
  Future<List<QuranAyah>> getPendingReviewPageAyahs(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > 604) return const [];
    final source = await (db.select(db.contentSourceRegistry)
          ..where((row) => row.sourceId.equals('tanzil-uthmani-v1.1')))
        .getSingleOrNull();
    if (source == null ||
        source.verificationStatus != 'checksum_verified_pending_review') {
      return const [];
    }
    return (db.select(db.quranAyahs)
          ..where((ayah) => ayah.pageNumber.equals(pageNumber))
          ..orderBy([(ayah) => OrderingTerm.asc(ayah.id)]))
        .get();
  }

  Future<List<QuranAyah>> getChapterAyahs(int chapterNumber) async {
    if (!await hasPublishableQuran) return const [];
    return (db.select(db.quranAyahs)
          ..where((t) => t.chapterNumber.equals(chapterNumber))
          ..orderBy([(t) => OrderingTerm.asc(t.ayahNumber)]))
        .get();
  }

  Future<QuranAyah?> getAyahByVerseKey(String verseKey) async {
    if (!await hasPublishableQuran) return null;
    return (db.select(db.quranAyahs)
          ..where((ayah) => ayah.verseKey.equals(verseKey)))
        .getSingleOrNull();
  }

  Future<List<QuranAyah>> getPageAyahs(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > 604 || !await hasPublishableQuran) {
      return const [];
    }
    return (db.select(db.quranAyahs)
          ..where((ayah) => ayah.pageNumber.equals(pageNumber))
          ..orderBy([(ayah) => OrderingTerm.asc(ayah.id)]))
        .get();
  }

  Future<List<QuranAyah>> searchPendingReview(String query, {int limit = 100}) async {
    final normalized = normalizeArabicSearch(query);
    if (normalized.isEmpty) return const [];
    final source = await (db.select(db.contentSourceRegistry)
          ..where((row) => row.sourceId.equals('tanzil-uthmani-v1.1')))
        .getSingleOrNull();
    if (source == null ||
        source.verificationStatus != 'checksum_verified_pending_review') {
      return const [];
    }
    return (db.select(db.quranAyahs)
          ..where((ayah) => ayah.searchText.like('%$normalized%'))
          ..limit(limit))
        .get();
  }

  Future<List<QuranAyah>> search(String query, {int limit = 100}) async {
    final normalized = normalizeArabicSearch(query);
    if (normalized.isEmpty || !await hasPublishableQuran) return const [];
    return (db.select(db.quranAyahs)
          ..where((t) => t.searchText.like('%$normalized%'))
          ..limit(limit))
        .get();
  }

  Future<bool> get hasPublishableQuran async {
    final sources = await (db.select(db.contentSourceRegistry)
          ..where((s) => s.contentType.equals('quran_hafs_uthmani') &
              s.verificationStatus.equals('verified')))
        .get();
    return sources.isNotEmpty;
  }

  /// Installs the bundled source once. A checksum-valid but unreviewed bundle
  /// remains pending and is never silently promoted to a publishable Mushaf.
  Future<void> ensureBundledTanzilQuranInstalled() async {
    final existing = await (db.select(db.contentSourceRegistry)
          ..where((source) => source.sourceId.equals('tanzil-uthmani-v1.1')))
        .getSingleOrNull();
    if (existing != null) return;
    await installBundledTanzilQuran();
  }

  /// Imports the raw Tanzil XML and sidecar manifest shipped in assets.
  /// The bundle remains unavailable to the reader until the manifest has been
  /// marked reviewed by a named editorial reviewer.
  Future<void> installBundledTanzilQuran() async {
    final xmlData = await rootBundle.load('assets/data/tanzil_uthmani_v1_1.xml');
    final xmlBytes = xmlData.buffer.asUint8List(xmlData.offsetInBytes, xmlData.lengthInBytes);
    final xmlText = utf8.decode(xmlBytes);
    final metadataData = await rootBundle.load('assets/data/tanzil_quran_metadata.xml');
    final metadataBytes = metadataData.buffer.asUint8List(
      metadataData.offsetInBytes,
      metadataData.lengthInBytes,
    );
    final metadataXmlText = utf8.decode(metadataBytes);
    final manifestText = await rootBundle.loadString('assets/data/tanzil_manifest.json');
    final decoded = jsonDecode(manifestText);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Tanzil sidecar manifest is invalid.');
    }
    final expectedMetadataHash = decoded['metadata_sha256']?.toString();
    final actualMetadataHash = sha256.convert(metadataBytes).toString();
    if (expectedMetadataHash != null && expectedMetadataHash.isNotEmpty &&
        expectedMetadataHash.toLowerCase() != actualMetadataHash.toLowerCase()) {
      throw const FormatException('Tanzil metadata SHA-256 does not match the sidecar manifest.');
    }
    final bundle = QuranBundle.fromTanzilXml(
      xmlText: xmlText,
      rawXmlSha256: sha256.convert(xmlBytes).toString(),
      metadataXmlText: metadataXmlText,
      publisherManifest: decoded,
    );
    await importBundle(bundle);
  }

  Future<void> importBundle(QuranBundle bundle) async {
    if (!bundle.structuralCountsMatch) {
      throw const FormatException('Quran bundle must contain all 114 surahs and 6236 unique ayahs with matching per-surah counts.');
    }
    if (!bundle.isPublishable && await hasPublishableQuran) {
      throw const FormatException('An unreviewed bundle cannot replace an already approved Mushaf.');
    }
    if (!bundle.checksumMatches) {
      throw const FormatException('Quran bundle SHA-256 does not match the publisher manifest.');
    }

    if (bundle.manifest.sourceId.trim().isEmpty ||
        bundle.manifest.publisher.trim().isEmpty ||
        bundle.manifest.edition.trim().isEmpty ||
        bundle.manifest.license.trim().isEmpty ||
        !bundle.manifest.sourceUrl.startsWith('https://')) {
      throw const FormatException('Publisher, edition, license, HTTPS source URL and source ID are required.');
    }
    if (bundle.manifest.editorReviewed && !bundle.isPublishable) {
      throw const FormatException('A reviewed bundle must include a named reviewer and pass all integrity checks.');
    }
    final verified = bundle.isPublishable;
    final now = DateTime.now();
    await db.transaction(() async {
      await db.delete(db.quranTafsirEntries).go();
      await (db.delete(db.contentSourceRegistry)..where((s) => s.contentType.equals('quran_hafs_uthmani') | s.contentType.equals('tafsir'))).go();
      await (db.delete(db.appSettings)..where((setting) =>
        setting.key.equals('quran_tafsir_selected_id') |
        setting.key.equals('quran_tafsir_selected_name') |
        setting.key.equals('quran_tafsir_selected_environment') |
        setting.key.like('qf_content_sync:%:tafsirs:%'))).go();
      await db.delete(db.quranAyahs).go();
      await db.delete(db.quranChapters).go();
      await db.batch((batch) {
        batch.insertAll(db.quranChapters, bundle.chapters.map((chapter) =>
          QuranChaptersCompanion.insert(
            chapterNumber: Value(chapter.number),
            arabicName: chapter.arabicName,
            transliteratedName: chapter.transliteratedName,
            revelationPlace: chapter.revelationPlace,
            versesCount: chapter.versesCount,
          )));
        batch.insertAll(db.quranAyahs, bundle.ayahs.map((ayah) =>
          QuranAyahsCompanion.insert(
            id: Value(ayah.id),
            chapterNumber: ayah.chapterNumber,
            ayahNumber: ayah.ayahNumber,
            verseKey: ayah.verseKey,
            textUthmani: ayah.textUthmani,
            searchText: normalizeArabicSearch(ayah.textUthmani),
            pageNumber: Value(ayah.pageNumber),
            juzNumber: Value(ayah.juzNumber),
          )));
        batch.insert(db.contentSourceRegistry, ContentSourceRegistryCompanion.insert(
          sourceId: bundle.manifest.sourceId,
          contentType: 'quran_hafs_uthmani',
          publisher: bundle.manifest.publisher,
          edition: bundle.manifest.edition,
          license: bundle.manifest.license,
          sourceUrl: bundle.manifest.sourceUrl,
          sha256: bundle.calculatedSha256,
          verificationStatus: verified ? 'verified' : 'checksum_verified_pending_review',
          retrievedAt: now,
          verifiedAt: Value(verified ? now : null),
          reviewer: Value(bundle.manifest.reviewer),
          notes: const Value('Imported from publisher bundle; text is preserved exactly.'),
        ));
      });
    });
  }

  Future<void> saveReadingPosition({required String verseKey, int? pageNumber}) async {
    await db.into(db.quranReadingPositions).insertOnConflictUpdate(
      QuranReadingPositionsCompanion.insert(
        profileId: 'default',
        verseKey: verseKey,
        pageNumber: Value(pageNumber),
        updatedAt: DateTime.now(),
      ),
    );
  }

  Stream<QuranReadingPosition?> watchReadingPosition() =>
      (db.select(db.quranReadingPositions)
            ..where((p) => p.profileId.equals('default')))
          .watchSingleOrNull();

  Future<void> addBookmark({required int surahNumber, required int ayahNumber, String? label}) async {
    final existing = await (db.select(db.bookmarks)..where((b) =>
      b.surahNumber.equals(surahNumber) & b.ayahNumber.equals(ayahNumber))).getSingleOrNull();
    if (existing != null) return;
    await db.into(db.bookmarks).insert(BookmarksCompanion.insert(
      surahNumber: surahNumber,
      ayahNumber: ayahNumber,
      label: Value(label),
      createdAt: DateTime.now(),
    ));
  }

  Stream<List<Bookmark>> watchBookmarks() =>
      (db.select(db.bookmarks)..orderBy([(b) => OrderingTerm.desc(b.createdAt)])).watch();

  Future<void> importReviewedTafsir({
    required String sourceId,
    required String publisher,
    required String edition,
    required String license,
    required String sourceUrl,
    required String expectedSha256,
    required String reviewer,
    required List<QuranTafsirData> entries,
  }) async {
    if (sourceId.trim().isEmpty || entries.isEmpty ||
        entries.map((entry) => entry.entryId).toSet().length != entries.length ||
        publisher.trim().isEmpty || edition.trim().isEmpty ||
        license.trim().isEmpty || reviewer.trim().isEmpty ||
        !sourceUrl.startsWith('https://')) {
      throw const FormatException('Tafsir import requires entries, publisher, edition, license, HTTPS source URL and named reviewer.');
    }
    if (!await hasPublishableQuran) {
      throw const FormatException('Install and verify the complete Quran bundle before importing tafsir.');
    }
    final knownAyahs = await db.select(db.quranAyahs).get();
    final ayahIdsByKey = {for (final ayah in knownAyahs) ayah.verseKey: ayah.id};
    final knownVerseKeys = ayahIdsByKey.keys.toSet();
    if (entries.any((entry) => !knownVerseKeys.contains(entry.verseKey) || entry.text.trim().isEmpty)) {
      throw const FormatException('Tafsir entries must reference existing Quran verses and contain non-empty text.');
    }
    final canonical = ([...entries]..sort((a, b) => a.entryId.compareTo(b.entryId)))
        .map((entry) => '${entry.entryId}\t${entry.verseKey}\t${entry.tafsirId}\t${entry.text}')
        .join('\n');
    final digest = sha256.convert(utf8.encode(canonical)).toString();
    if (digest.toLowerCase() != expectedSha256.toLowerCase()) {
      throw const FormatException('Tafsir SHA-256 does not match its publisher manifest.');
    }
    final now = DateTime.now();
    await db.transaction(() async {
      await (db.delete(db.quranTafsirEntries)..where((t) => t.sourceId.equals(sourceId))).go();
      await (db.delete(db.contentSourceRegistry)..where((s) => s.sourceId.equals(sourceId))).go();
      await db.batch((batch) {
        batch.insertAll(db.quranTafsirEntries, entries.map((entry) =>
          QuranTafsirEntriesCompanion.insert(
            entryId: entry.entryId,
            verseKey: entry.verseKey,
            tafsirId: entry.tafsirId,
            tafsirName: entry.tafsirName,
            tafsirContent: entry.text,
            sourceId: sourceId,
            startVerseId: Value(ayahIdsByKey[entry.verseKey]),
            endVerseId: Value(ayahIdsByKey[entry.verseKey]),
          )));
        batch.insert(db.contentSourceRegistry, ContentSourceRegistryCompanion.insert(
          sourceId: sourceId,
          contentType: 'tafsir',
          publisher: publisher,
          edition: edition,
          license: license,
          sourceUrl: sourceUrl,
          sha256: digest,
          verificationStatus: 'verified',
          retrievedAt: now,
          verifiedAt: Value(now),
          reviewer: Value(reviewer),
          notes: const Value('Tafsir imported with matching publisher checksum and editorial review.'),
        ));
      });
    });
  }

  Future<void> replaceSyncedTafsirResource({
    required int resourceId,
    required String resourceName,
    required List<Map<String, dynamic>> records,
  }) async {
    if (!await hasPublishableQuran) {
      throw const FormatException('Install and verify the complete Quran before syncing tafsir.');
    }
    if (resourceId <= 0 || records.isEmpty) {
      throw const FormatException('The tafsir snapshot is empty or has an invalid resource ID.');
    }
    final sourceId = 'qf-sync-tafsir-$resourceId';
    final entries = <QuranTafsirEntriesCompanion>[];
    final canonicalRows = <String>[];
    for (final row in records) {
      final entry = _syncedTafsirCompanion(
        resourceId: resourceId,
        resourceName: resourceName,
        sourceId: sourceId,
        row: row,
      );
      if (entry == null) continue;
      entries.add(entry);
      canonicalRows.add('${entry.entryId.value}\t${entry.verseKey.value}\t${entry.startVerseId.value}\t${entry.endVerseId.value}\t${entry.tafsirContent.value}');
    }
    if (entries.isEmpty) throw const FormatException('No usable tafsir records in the Content Sync snapshot.');
    canonicalRows.sort();
    final digest = sha256.convert(utf8.encode(canonicalRows.join('\n'))).toString();
    final now = DateTime.now();
    await db.transaction(() async {
      await (db.delete(db.quranTafsirEntries)..where((entry) => entry.sourceId.equals(sourceId))).go();
      await db.batch((batch) {
        batch.insertAll(db.quranTafsirEntries, entries);
        batch.insert(db.contentSourceRegistry, ContentSourceRegistryCompanion.insert(
          sourceId: sourceId,
          contentType: 'tafsir',
          publisher: 'Quran Foundation',
          edition: 'Content Sync · tafsir resource $resourceId',
          license: 'Quran Foundation Content Sync managed copy; use and storage are subject to the current Developer Terms.',
          sourceUrl: 'https://api-docs.quran.foundation/docs/tutorials/content-sync/getting-started/',
          sha256: digest,
          verificationStatus: 'content_sync_managed',
          retrievedAt: now,
          verifiedAt: const Value(null),
          notes: const Value('Maintained via Content Sync. Sync at least every 7 days when connectivity permits.'),
        ), mode: InsertMode.insertOrReplace);
      });
    });
  }

  Future<void> upsertSyncedTafsirRow({
    required int resourceId,
    required String resourceName,
    required Map<String, dynamic> row,
  }) async {
    final sourceId = 'qf-sync-tafsir-$resourceId';
    final entry = _syncedTafsirCompanion(
      resourceId: resourceId,
      resourceName: resourceName,
      sourceId: sourceId,
      row: row,
    );
    if (entry == null) return;
    await db.into(db.quranTafsirEntries).insertOnConflictUpdate(entry);
  }

  Future<void> deleteSyncedTafsirRow({required int resourceId, required String recordKey}) async {
    final sourceId = 'qf-sync-tafsir-$resourceId';
    await (db.delete(db.quranTafsirEntries)..where((entry) =>
      entry.sourceId.equals(sourceId) & entry.entryId.equals('$resourceId:$recordKey'))).go();
  }

  Future<void> removeSyncedTafsirResource(int resourceId) async {
    final sourceId = 'qf-sync-tafsir-$resourceId';
    await db.transaction(() async {
      await (db.delete(db.quranTafsirEntries)..where((entry) => entry.sourceId.equals(sourceId))).go();
      await (db.delete(db.contentSourceRegistry)..where((source) => source.sourceId.equals(sourceId))).go();
    });
  }

  QuranTafsirEntriesCompanion? _syncedTafsirCompanion({
    required int resourceId,
    required String resourceName,
    required String sourceId,
    required Map<String, dynamic> row,
  }) {
    final text = row['text']?.toString() ?? '';
    final id = row['id']?.toString() ?? row['record_key']?.toString();
    if (id == null || text.trim().isEmpty) return null;
    final verseKey = row['group_verse_key_from']?.toString() ?? row['verse_key']?.toString() ?? '';
    final exactAyahId = (row['verse_id'] as num?)?.toInt();
    final startId = (row['start_verse_id'] as num?)?.toInt() ?? exactAyahId;
    final endId = (row['end_verse_id'] as num?)?.toInt() ?? exactAyahId ?? startId;
    if (startId == null || endId == null || startId < 1 || endId < startId || endId > 6236) return null;
    return QuranTafsirEntriesCompanion.insert(
      entryId: '$resourceId:$id',
      verseKey: verseKey,
      tafsirId: '$resourceId',
      tafsirName: row['resource_name']?.toString() ?? resourceName,
      tafsirContent: text,
      sourceId: sourceId,
      startVerseId: Value(startId),
      endVerseId: Value(endId),
    );
  }

  Future<List<QuranTafsirEntry>> getTafsir(String verseKey) async {
    final ayah = await (db.select(db.quranAyahs)
          ..where((row) => row.verseKey.equals(verseKey)))
        .getSingleOrNull();
    if (ayah == null) return const [];
    final sources = await (db.select(db.contentSourceRegistry)
          ..where((source) => source.contentType.equals('tafsir') &
              (source.verificationStatus.equals('verified') |
               source.verificationStatus.equals('content_sync_managed'))))
        .get();
    final ids = sources.map((source) => source.sourceId).toList();
    if (ids.isEmpty) return const [];
    return (db.select(db.quranTafsirEntries)
          ..where((entry) => entry.sourceId.isIn(ids) &
              ((entry.startVerseId.isSmallerOrEqualValue(ayah.id) &
                entry.endVerseId.isBiggerOrEqualValue(ayah.id)) |
               entry.verseKey.equals(verseKey))))
        .get();
  }
}
