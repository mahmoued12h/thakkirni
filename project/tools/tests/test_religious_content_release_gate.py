from pathlib import Path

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
