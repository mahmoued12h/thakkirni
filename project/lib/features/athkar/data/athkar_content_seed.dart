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

        for (final source in decoded['sources'] as List<dynamic>) {
          final item = source as Map<String, dynamic>;
          final sourceId = item['source_id'] as String;
          final existing = await (db.select(db.contentSourceRegistry)
                ..where((row) => row.sourceId.equals(sourceId)))
              .getSingleOrNull();
          if (existing != null) {
            await (db.update(db.contentSourceRegistry)
                  ..where((row) => row.sourceId.equals(sourceId)))
                .write(const ContentSourceRegistryCompanion(
              verificationStatus: Value('pending_editorial_review'),
              verifiedAt: Value(null),
              reviewer: Value(null),
            ));
            continue;
          }

          await db.into(db.contentSourceRegistry).insert(
            ContentSourceRegistryCompanion.insert(
              sourceId: sourceId,
              contentType: item['content_type'] as String,
              publisher: item['publisher'] as String,
              edition: item['edition'] as String,
              license: item['license'] as String,
              sourceUrl: item['source_url'] as String,
              sha256: item['sha256'] as String,
              verificationStatus: 'pending_editorial_review',
              retrievedAt: now,
              verifiedAt: const Value(null),
              reviewer: const Value(null),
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
            await (db.update(db.athkarCatalog)
                  ..where((row) => row.itemId.equals(itemId)))
                .write(const AthkarCatalogCompanion(
              verificationStatus: Value('pending_editorial_review'),
            ));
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
              verificationStatus: 'pending_editorial_review',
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
            await (db.update(db.hadithCatalog)
                  ..where((row) => row.hadithId.equals(hadithId)))
                .write(const HadithCatalogCompanion(
              verificationStatus: Value('pending_editorial_review'),
            ));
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
              verificationStatus: 'pending_editorial_review',
            ),
          );
        }
      });
    }
  }
}
