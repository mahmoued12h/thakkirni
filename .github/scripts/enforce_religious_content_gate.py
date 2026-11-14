#!/usr/bin/env python3
"""Enforce approved-only religious content display without mutating bundled data."""
from pathlib import Path

root = Path("project")
seed = root / "lib/features/athkar/data/athkar_content_seed.dart"
screen = root / "lib/features/athkar/presentation/athkar_screen.dart"

if not seed.is_file() or not screen.is_file():
    raise SystemExit("Religious content source files are missing.")

seed_source = seed.read_text(encoding="utf-8")
expected_batches = (
    "approved_religious_content_batch_001.json",
    "approved_religious_content_batch_002.json",
    "approved_religious_content_batch_003.json",
)
missing = [name for name in expected_batches if name not in seed_source]
if missing:
    raise SystemExit(f"Bundled reviewed content batches are missing from the installer: {missing}")
if "db.delete(" in seed_source:
    raise SystemExit("The content installer must remain non-destructive.")

source = screen.read_text(encoding="utf-8")
athkar_query = "db.select(db.athkarCatalog)"
hadith_query = "db.select(db.hadithCatalog)"
for query in (athkar_query, hadith_query):
    if source.count(query) != 1:
        raise SystemExit(f"Expected exactly one UI query for {query!r}; refusing an ambiguous patch.")

# Restrict both visible streams to records whose editorial status is approved.
old_athkar = "stream: db.select(db.athkarCatalog).watch(),"
new_athkar = """stream: (db.select(db.athkarCatalog)
                  ..where((row) => row.verificationStatus.equals('approved'))).watch(),"""
old_hadith = "stream: db.select(db.hadithCatalog).watch(),"
new_hadith = """stream: (db.select(db.hadithCatalog)
                      ..where((row) => row.verificationStatus.equals('approved'))).watch(),"""

if old_athkar in source and old_hadith in source:
    source = source.replace(old_athkar, new_athkar, 1)
    source = source.replace(old_hadith, new_hadith, 1)
elif source.count("verificationStatus.equals('approved')") != 2:
    raise SystemExit("Religious UI streams are not safely restricted to approved records.")

source = source.replace(
    "المحتوى التجريبي يحمل مصدره ومرجعه، لكنه ينتظر المطابقة على الطبعة المعتمدة والمراجعة العلمية قبل اعتماده للنشر.",
    "لا يُعرض أي نص ديني قبل التحقق من لفظه ومصدره ومراجعته واعتماده. المحتوى غير المعتمد غير متاح داخل التطبيق."
)
screen.write_text(source, encoding="utf-8")
print("Verified all three bundled content batches are retained; only approved records reach the UI.")
