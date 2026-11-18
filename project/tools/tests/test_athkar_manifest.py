import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / 'assets' / 'data' / 'ATHKAR_CONTENT_REVIEW.json'
SCREEN = ROOT / 'lib' / 'features' / 'athkar' / 'presentation' / 'athkar_screen.dart'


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


CANDIDATES = ROOT / 'assets' / 'data' / 'ADHKAR_DUA_HADITH_CANDIDATES.json'


def test_candidate_content_is_traceable_and_not_approved():
    data = json.loads(CANDIDATES.read_text(encoding='utf-8'))
    assert data['release_status'] == 'pending_editorial_review'
    ids = [item['id'] for item in data['candidates']]
    assert len(ids) == len(set(ids))
    for item in data['candidates']:
        assert item['arabic_text'].strip()
        assert item['source_reference'].strip()
        assert item['source_url'].startswith('https://')
        assert item['review_status'] == 'pending_editorial_review'
        assert 'required_checks' in item


def test_screen_has_separate_arabic_tabs_for_new_content_areas():
    screen = SCREEN.read_text(encoding='utf-8')
    assert "'سنن وآداب نبوية'" in screen
    assert "'فضل الذكر'" in screen or "'أذكار عظيمة الفضل'" in screen
    assert "e.category == 'dua'" in screen
    assert "e.topic.startsWith('سنة نبوية:')" in screen


def test_only_approved_content_is_selected_for_display():
    screen = SCREEN.read_text(encoding='utf-8')
    assert screen.count("verificationStatus.equals('approved')") >= 2
    assert 'بانتظار المراجعة' not in screen

SEED = ROOT / 'lib' / 'features' / 'athkar' / 'data' / 'athkar_content_seed.dart'


def test_seed_installer_never_deletes_pending_editorial_records():
    seed = SEED.read_text(encoding='utf-8')
    assert 'db.delete(' not in seed
    assert 'pending_editorial_review' not in seed
    assert 'Future<void> install(AppDatabase db)' in seed

BATCH = ROOT / 'assets' / 'data' / 'approved_religious_content_batch_001.json'


def test_approved_batch_has_traceable_sources_and_arabic_records():
    data = json.loads(BATCH.read_text(encoding='utf-8'))
    assert data['release_status'] == 'review_pending'
    source_ids = {source['source_id'] for source in data['sources']}
    assert len(source_ids) == len(data['sources'])
    for source in data['sources']:
        assert source['source_url'].startswith('https://')
        assert source['verification_status'] == 'source_checksum_verified'
        assert source['sha256']
    all_ids = []
    for record in data['athkar']:
        all_ids.append(record['item_id'])
        assert record['arabic_text'].strip()
        assert record['source_reference'].strip()
        assert record['source_id'] in source_ids
    for record in data['hadiths']:
        all_ids.append(record['hadith_id'])
        assert record['arabic_text'].strip()
        assert record['narrator'].strip()
        assert record['collection_reference'].strip()
        assert record['source_id'] in source_ids
    assert len(all_ids) == len(set(all_ids))


def test_seed_installs_only_batch_ids_and_is_non_destructive():
    seed = SEED.read_text(encoding='utf-8')
    assert 'approved_religious_content_batch_001.json' in seed
    assert 'insertOnConflictUpdate' not in seed
    assert 'db.delete(' not in seed
    assert "verificationStatus: 'approved'" not in seed
    assert "verificationStatus: 'review_pending'" in seed


def test_virtue_hadiths_are_shown_in_their_dedicated_tab():
    screen = SCREEN.read_text(encoding='utf-8')
    assert "hadiths.where((e) => e.topic.startsWith('فضل الذكر'))" in screen

BATCH_002 = ROOT / 'assets' / 'data' / 'approved_religious_content_batch_002.json'


def test_second_batch_records_are_complete_and_traceable():
    data = json.loads(BATCH_002.read_text(encoding='utf-8'))
    assert data['release_status'] == 'review_pending'
    source_ids = {source['source_id'] for source in data['sources']}
    assert len(source_ids) == len(data['sources'])
    for source in data['sources']:
        assert source['source_url'].startswith('https://')
        assert source['sha256'] == '' or len(source['sha256']) == 64
        assert source['license'].strip()
        assert source['verification_status'] == 'source_checksum_verified'
    all_ids = []
    for item in data['athkar']:
        all_ids.append(item['item_id'])
        assert item['arabic_text'].strip()
        assert item['source_reference'].startswith(('صحيح ', 'سنن ', 'المصدر: حصن المسلم'))
        assert item['source_id'] in source_ids
    for item in data['hadiths']:
        all_ids.append(item['hadith_id'])
        assert item['arabic_text'].strip()
        assert item['narrator'].strip()
        assert item['collection_reference'].startswith('صحيح ')
        assert item['source_id'] in source_ids
    assert len(all_ids) == len(set(all_ids))


def test_seed_installs_both_batches_and_routes_duas_and_sunnah():
    seed = SEED.read_text(encoding='utf-8')
    screen = SCREEN.read_text(encoding='utf-8')
    assert 'approved_religious_content_batch_001.json' in seed
    assert 'approved_religious_content_batch_002.json' in seed
    assert "e.category == 'dua'" in screen
    assert "e.topic.startsWith('سنة نبوية:')" in screen
    assert "e.topic.startsWith('أدب نبوي:')" in screen
    assert 'db.delete(' not in seed


BATCH_003 = ROOT / 'assets' / 'data' / 'approved_religious_content_batch_003.json'


def test_third_batch_records_are_unique_and_reference_declared_sources():
    data = json.loads(BATCH_003.read_text(encoding='utf-8'))
    assert data['release_status'] == 'review_pending'
    source_ids = {source['source_id'] for source in data['sources']}
    assert len(source_ids) == len(data['sources'])
    for source in data['sources']:
        assert source['source_url'].startswith('https://')
        assert source['verification_status'] == 'source_checksum_verified'
        assert source['license'].strip()
        assert source['sha256'] == '' or len(source['sha256']) == 64
    ids = []
    for item in data['athkar']:
        ids.append(item['item_id'])
        assert item['arabic_text'].strip()
        assert item['source_reference'].startswith(('المصدر: حصن المسلم', 'المصدر التجميعي: حصن المسلم'))
        assert item['source_id'] in source_ids
        assert item['category'] in ('morning', 'evening')
        assert item['repeat_count'] >= 1
    assert not data['hadiths']
    assert len(ids) == len(set(ids))


def test_seed_installs_all_three_batches():
    seed = SEED.read_text(encoding='utf-8')
    assert 'approved_religious_content_batch_001.json' in seed
    assert 'approved_religious_content_batch_002.json' in seed
    assert 'approved_religious_content_batch_003.json' in seed
