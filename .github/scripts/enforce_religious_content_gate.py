#!/usr/bin/env python3
"""Release safety gate: unreviewed religious text must never be shown in the app."""
from pathlib import Path

root = Path("project")
seed = root / "lib/features/athkar/data/athkar_content_seed.dart"
screen = root / "lib/features/athkar/presentation/athkar_screen.dart"

seed.write_text("""import 'package:drift/drift.dart';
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
""", encoding="utf-8")

s = screen.read_text(encoding="utf-8")
old_athkar = "stream: db.select(db.athkarCatalog).watch(),"
new_athkar = """stream: (db.select(db.athkarCatalog)
                  ..where((row) => row.verificationStatus.equals('approved'))).watch(),"""
old_hadith = "stream: db.select(db.hadithCatalog).watch(),"
new_hadith = """stream: (db.select(db.hadithCatalog)
                      ..where((row) => row.verificationStatus.equals('approved'))).watch(),"""
if s.count(old_athkar) == 1 and s.count(old_hadith) == 1:
    s = s.replace(old_athkar, new_athkar).replace(old_hadith, new_hadith)
elif s.count("verificationStatus.equals('approved')") == 2:
    print("Religious UI streams are already restricted to approved content; skipping.")
else:
    candidates = [line.strip() for line in s.splitlines() if "stream:" in line or "athkarCatalog" in line or "hadithCatalog" in line]
    raise SystemExit("Could not safely identify religious content streams. Candidates: " + repr(candidates[:30]))
# Make the notice explicit: only reviewed/approved material is publishable.
s = s.replace(
    "المحتوى التجريبي يحمل مصدره ومرجعه، لكنه ينتظر المطابقة على الطبعة المعتمدة والمراجعة العلمية قبل اعتماده للنشر.",
    "لا يُعرض أي نص ديني قبل التحقق من لفظه ومصدره ومراجعته واعتماده. المحتوى غير المعتمد غير متاح داخل التطبيق."
)
s = s.replace(
    "المتبقي: $remaining من ${item.repeatCount}",
    "المتبقي: $remaining من ${item.repeatCount}"
)
screen.write_text(s, encoding="utf-8")

# Add an executable release gate to the extracted project's Python tests.
tests = root / "tools/tests/test_religious_content_release_gate.py"
tests.write_text("""from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_unreviewed_athkar_seed_is_never_published():
    source = (ROOT / 'lib/features/athkar/data/athkar_content_seed.dart').read_text(encoding='utf-8')
    assert 'pending_editorial_review' in source
    assert 'db.delete(db.athkarCatalog)' in source
    assert 'db.delete(db.hadithCatalog)' in source
    assert 'db.delete(db.contentSourceRegistry)' in source
    assert 'insert(' not in source


def test_only_approved_religious_records_reach_ui():
    source = (ROOT / 'lib/features/athkar/presentation/athkar_screen.dart').read_text(encoding='utf-8')
    assert source.count("verificationStatus.equals('approved')") == 2
""", encoding="utf-8")

print("Religious-content publication gate installed: pending records purged and only approved records can reach the UI.")
