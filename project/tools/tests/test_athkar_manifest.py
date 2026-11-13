import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / 'assets' / 'data' / 'ATHKAR_CONTENT_REVIEW.json'


def test_manifest_never_claims_public_release_approval():
    data = json.loads(MANIFEST.read_text(encoding='utf-8'))
    assert data['release_status'] == 'not_approved_for_public_release'
    assert all(item['status'] == 'pending_editorial_review' for item in data['entries'])


def test_every_record_has_a_reference_and_source_url():
    data = json.loads(MANIFEST.read_text(encoding='utf-8'))
    for item in data['entries']:
        assert item.get('reference')
        assert item.get('source_url', '').startswith('https://')
        assert item.get('id')


def test_manifest_ids_are_unique():
    data = json.loads(MANIFEST.read_text(encoding='utf-8'))
    ids = [item['id'] for item in data['entries']]
    assert len(ids) == len(set(ids))
