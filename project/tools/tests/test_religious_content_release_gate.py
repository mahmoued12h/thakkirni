import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_bundled_seed_never_grants_religious_approval():
    seed = (ROOT / 'lib/features/athkar/data/athkar_content_seed.dart').read_text(encoding='utf-8')
    assert "verificationStatus: 'approved'" not in seed
    assert "verificationStatus: 'review_pending'" in seed
    assert "verificationStatus: 'source_checksum_verified'" in seed
    assert 'db.delete(' not in seed
    assert 'verifiedAt: Value(now)' in seed
    for batch in (
        'approved_religious_content_batch_001.json',
        'approved_religious_content_batch_002.json',
        'approved_religious_content_batch_003.json',
    ):
        assert batch in seed
        payload = json.loads((ROOT / 'assets/data' / batch).read_text(encoding='utf-8'))
        assert payload['release_status'] == 'review_pending'
        for source in payload.get('sources', []):
            assert source.get('verification_status') == 'source_checksum_verified'
        for group in ('athkar', 'hadiths'):
            for item in payload.get(group, []):
                assert item.get('verification_status', 'review_pending') != 'approved'


def test_legacy_auto_approved_rows_are_demoted_on_database_upgrade():
    database = (ROOT / 'lib/core/database/app_database.dart').read_text(encoding='utf-8')
    assert 'schemaVersion => 11' in database
    assert "verification_status = 'review_pending'" in database
    assert "verification_status = 'source_checksum_verified'" in database
    assert 'verified_at = NULL, reviewer = NULL' in database


def test_only_explicitly_approved_religious_records_reach_ui():
    source = (ROOT / 'lib/features/athkar/presentation/athkar_screen.dart').read_text(encoding='utf-8')
    assert source.count("verificationStatus.equals('approved')") == 2


def test_smart_search_never_indexes_pending_hadith():
    source = (ROOT / 'lib/features/search/presentation/search_screen.dart').read_text(encoding='utf-8')
    assert "r.verificationStatus.equals('approved')" in source
    assert "r.verificationStatus.isIn(['approved', 'review_pending'])" not in source
