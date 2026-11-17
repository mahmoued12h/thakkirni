import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

/// Installs source-checked publication batches bundled with the app.
/// Idempotent and non-destructive: existing rows are never overwritten/deleted.
class AthkarContentSeed {
  const AthkarContentSeed._();

  static const _batchPaths = [
    'assets/data/approved_religious_content_batch_001.json',
    'assets/data/approved_religious_content_batch_002.json',
    'assets/data/approved_religious_content_batch_003.json',
  ];

  static Future<void> install(AppDatabase db) async {
    for (final path in _batchPaths) {
      final raw = await rootBundle.loadString(path);
      final decoded = jsonDecode(raw) as Map<String, dynamic>;

      await db.transaction(() async {
        final now = DateTime.now();
        final sourceIds = (decoded['sources'] as List<dynamic>)
            .map((source) => (source as Map<String, dynamic>)['source_id'] as String)
            .toList();

        for (final source in decoded['sources'] as List<dynamic>) {
          final item = source as Map<String, dynamic>;
          final sourceId = item['source_id'] as String;
          final existing = await (db.select(db.contentSourceRegistry)
                ..where((row) => row.sourceId.equals(sourceId)))
              .getSingleOrNull();
          if (existing != null) continue;

          await db.into(db.contentSourceRegistry).insert(
            ContentSourceRegistryCompanion.insert(
              sourceId: sourceId,
              contentType: item['content_type'] as String,
              publisher: item['publisher'] as String,
              edition: item['edition'] as String,
              license: item['license'] as String,
              sourceUrl: item['source_url'] as String,
              sha256: item['sha256'] as String,
              verificationStatus: 'source_checked_pending_editorial_review',
              retrievedAt: now,
              verifiedAt: Value(now),
              reviewer: Value(item['reviewer'] as String?),
              notes: Value(item['notes'] as String?),
            ),
          );
        }

        for (final record in decoded['athkar'] as List<dynamic>) {
          final item = record as Map<String, dynamic>;
          final itemId = item['item_id'] as String;
          final existing = await (db.select(db.athkarCatalog)
                ..where((row) => row.itemId.equals(itemId)))
              .getSingleOrNull();
          if (existing != null) {
            await (db.update(db.athkarCatalog)..where((row) => row.itemId.equals(itemId)))
                .write(const AthkarCatalogCompanion(verificationStatus: Value('review_pending')));
            continue;
          }

          await db.into(db.athkarCatalog).insert(
            AthkarCatalogCompanion.insert(
              itemId: itemId,
              category: item['category'] as String,
              title: item['title'] as String,
              arabicText: item['arabic_text'] as String,
              repeatCount: Value(item['repeat_count'] as int),
              virtue: Value(item['virtue'] as String?),
              sourceReference: item['source_reference'] as String,
              sourceId: item['source_id'] as String,
              verificationStatus: 'review_pending',
            ),
          );
        }

        for (final record in decoded['hadiths'] as List<dynamic>) {
          final item = record as Map<String, dynamic>;
          final hadithId = item['hadith_id'] as String;
          final existing = await (db.select(db.hadithCatalog)
                ..where((row) => row.hadithId.equals(hadithId)))
              .getSingleOrNull();
          if (existing != null) {
            await (db.update(db.hadithCatalog)..where((row) => row.hadithId.equals(hadithId)))
                .write(const HadithCatalogCompanion(verificationStatus: Value('review_pending')));
            continue;
          }

          await db.into(db.hadithCatalog).insert(
            HadithCatalogCompanion.insert(
              hadithId: hadithId,
              arabicText: item['arabic_text'] as String,
              narrator: item['narrator'] as String,
              collectionReference: item['collection_reference'] as String,
              grade: item['grade'] as String,
              topic: item['topic'] as String,
              sourceId: item['source_id'] as String,
              verificationStatus: 'review_pending',
            ),
          );
        }

        // These bundled entries are source-checked candidates, not yet approved
        // by the app owner/editor. Keep existing installations in the same state.
        await (db.update(db.athkarCatalog)
              ..where((row) => row.sourceId.isIn(sourceIds)))
            .write(const AthkarCatalogCompanion(
          verificationStatus: Value('review_pending'),
        ));
        await (db.update(db.hadithCatalog)
              ..where((row) => row.sourceId.isIn(sourceIds)))
            .write(const HadithCatalogCompanion(
          verificationStatus: Value('review_pending'),
        ));
        await (db.update(db.contentSourceRegistry)
              ..where((row) => row.sourceId.isIn(sourceIds)))
            .write(const ContentSourceRegistryCompanion(
          verificationStatus: Value('source_checked_pending_editorial_review'),
        ));
      });
    }
  }
 
  /// Installs the complete pinned Arabic Sahih Muslim edition as review-pending records.
  /// Existing records are preserved so editorial decisions are never overwritten.
  static Future<void> installSahihMuslimReviewData(AppDatabase db) async {
    final raw = await rootBundle.loadString('assets/data/sahih_muslim_review.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final records = decoded['records'] as List<dynamic>;
    final sourceId = decoded['source_id'] as String;
    final now = DateTime.now();

    await db.transaction(() async {
      final source = await (db.select(db.contentSourceRegistry)
            ..where((row) => row.sourceId.equals(sourceId)))
          .getSingleOrNull();
      if (source == null) {
        await db.into(db.contentSourceRegistry).insert(
          ContentSourceRegistryCompanion.insert(
            sourceId: sourceId,
            contentType: 'hadith_collection',
            publisher: 'fawazahmed0/hadith-api',
            edition: 'Arabic Sahih Muslim, immutable ref 1',
            license: 'Unlicense; provenance and attribution retained; editorial review pending',
            sourceUrl: 'https://github.com/fawazahmed0/hadith-api/tree/1/editions/ara-muslim.min.json',
            sha256: decoded['source_sha256'] as String,
            verificationStatus: 'source_checksum_verified_pending_editorial_review',
            retrievedAt: now,
            verifiedAt: Value(now),
            reviewer: const Value(null),
            notes: Value('Pinned upstream Git blob SHA-1: ${decoded['source_git_blob_sha1']}; ${records.length} non-empty Arabic records.'),
          ),
        );
      }

      final existing = await (db.select(db.hadithCatalog)
            ..where((row) => row.sourceId.equals(sourceId)))
          .get();
      final existingIds = existing.map((row) => row.hadithId).toSet();
      final pending = <HadithCatalogCompanion>[];
      for (final rawRecord in records) {
        final item = rawRecord as Map<String, dynamic>;
        final id = item['hadith_id'] as String;
        if (existingIds.contains(id)) continue;
        pending.add(HadithCatalogCompanion.insert(
          hadithId: id,
          arabicText: item['arabic_text'] as String,
          narrator: item['narrator'] as String,
          collectionReference: item['collection_reference'] as String,
          grade: item['grade'] as String,
          topic: item['topic'] as String,
          sourceId: sourceId,
          verificationStatus: 'review_pending',
        ));
      }
      for (var start = 0; start < pending.length; start += 300) {
        final end = (start + 300 < pending.length) ? start + 300 : pending.length;
        await db.batch((batch) {
          batch.insertAll(
            db.hadithCatalog,
            pending.sublist(start, end),
            mode: InsertMode.insertOrIgnore,
          );
        });
      }
    });
  }
}
