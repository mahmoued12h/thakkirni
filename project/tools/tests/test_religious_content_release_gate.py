import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def test_bundled_seed_is_non_destructive_and_installs_only_reviewed_batches():
    seed = (ROOT / 'lib/features/athkar/data/athkar_content_seed.dart').read_text(encoding='utf-8')
    assert 'pending_editorial_review' not in seed
    assert 'db.delete(' not in seed
    assert 'insert(' in seed
    for batch in (
        'approved_religious_content_batch_001.json',
        'approved_religious_content_batch_002.json',
        'approved_religious_content_batch_003.json',
    ):
        assert batch in seed
        payload = json.loads((ROOT / 'assets/data' / batch).read_text(encoding='utf-8'))
        assert payload['release_status'] == 'approved_source_checked'
        for source in payload.get('sources', []):
            assert source.get('verification_status') == 'approved'
        for group in ('athkar', 'hadiths'):
            for item in payload.get(group, []):
                assert item.get('verification_status', 'approved') == 'approved'


def test_only_approved_religious_records_reach_ui():
    source = (ROOT / 'lib/features/athkar/presentation/athkar_screen.dart').read_text(encoding='utf-8')
    assert source.count("verificationStatus.equals('approved')") == 2
