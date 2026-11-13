import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

/// Release-safe policy: unreviewed seed material is never installed or displayed.
/// Content may be inserted only by a separately reviewed and approved content
/// publication pipeline.
class AthkarContentSeed {
  const AthkarContentSeed._();

  static Future<void> install(AppDatabase db) async {
    await db.transaction(() async {
      await (db.delete(db.athkarCatalog)
            ..where((row) => row.verificationStatus.equals('pending_editorial_review')))
          .go();
      await (db.delete(db.hadithCatalog)
            ..where((row) => row.verificationStatus.equals('pending_editorial_review')))
          .go();
      await (db.delete(db.contentSourceRegistry)
            ..where((row) => row.verificationStatus.equals('pending_editorial_review')))
          .go();
    });
  }
}
