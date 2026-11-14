import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

/// Release-safe policy: unreviewed seed material is never installed or displayed.
///
/// This installer intentionally performs no destructive cleanup. Pending
/// editorial records may contain work in progress and must remain available
/// across app launches. A future publication pipeline must use explicit,
/// versioned migrations and must never delete records solely because they are
/// awaiting review.
class AthkarContentSeed {
  const AthkarContentSeed._();

  static Future<void> install(AppDatabase db) async {
    // Reserved for a reviewed, idempotent seed publication pipeline.
    // Do not delete or rewrite pending editorial records here.
  }
}
