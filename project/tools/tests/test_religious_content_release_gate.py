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
    assert 'schemaVersion => 12' in database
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


def test_unreviewed_quran_is_not_readable_or_searchable():
    repository = (ROOT / 'lib/features/quran/data/quran_repository.dart').read_text(encoding='utf-8')
    search = (ROOT / 'lib/features/search/presentation/search_screen.dart').read_text(encoding='utf-8')
    assert "source.verificationStatus == 'verified'" in repository
    assert 'hasReadableQuran async => hasPublishableQuran' in repository
    assert 'QuranRepository(db).hasPublishableQuran' in search
    assert "s.verificationStatus.isIn(['verified', 'checksum_verified_pending_review'])" not in repository


def test_android_declares_only_required_network_and_user_feature_permissions():
    manifest = (ROOT / 'android/app/src/main/AndroidManifest.xml').read_text(encoding='utf-8')
    assert 'android.permission.INTERNET' in manifest
    assert 'android.permission.ACCESS_FINE_LOCATION' in manifest
    assert 'android.permission.ACCESS_COARSE_LOCATION' in manifest
    assert 'android.permission.POST_NOTIFICATIONS' in manifest
    assert 'android.permission.SCHEDULE_EXACT_ALARM' in manifest
    assert 'android.permission.RECEIVE_BOOT_COMPLETED' in manifest
    assert 'android.permission.CAMERA' not in manifest
    assert 'android.permission.RECORD_AUDIO' not in manifest


def test_location_and_notification_permissions_are_contextual_and_opt_in():
    shell = (ROOT / 'lib/features/home/presentation/home_shell.dart').read_text(encoding='utf-8')
    home = (ROOT / 'lib/features/home/presentation/home_screen.dart').read_text(encoding='utf-8')
    adhan = (ROOT / 'lib/features/prayers/data/adhan_audio_service.dart').read_text(encoding='utf-8')
    settings = (ROOT / 'lib/features/prayers/presentation/adhan_settings_card.dart').read_text(encoding='utf-8')
    assert 'final Set<int> _visited = {0}' in shell
    assert '_visited.contains(i) ? pages[i]' in shell
    assert 'ref.watch(prayerScheduleProvider)' not in home
    assert 'requestAlertPermission: false' in adhan
    assert 'requestSoundPermission: false' in adhan
    assert 'requestPermissions()' in adhan
    assert "prefs.getBool(_prayerKey(prayer)) ?? false" in adhan
    assert "prefs.getBool(_reminderEnabledKey) ?? false" in adhan
    assert 'value && !await service.requestPermissions()' in settings


def test_hadith_schema_can_record_exact_edition_grading_and_editorial_review():
    database = (ROOT / 'lib/core/database/app_database.dart').read_text(encoding='utf-8')
    for field in ('sourceEdition', 'sourceNumbering', 'sourceUrl', 'sourceVersion', 'gradingAuthority', 'reviewer', 'reviewedAt'):
        assert f'get {field} =>' in database
    assert 'if (from < 12)' in database
    assert 'm.addColumn(hadithCatalog, hadithCatalog.gradingAuthority)' in database
    assert 'm.addColumn(hadithCatalog, hadithCatalog.reviewedAt)' in database
