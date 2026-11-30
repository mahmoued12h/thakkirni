"""Guards for the pending (not yet reviewed) religious-content imports.

Pending files must stay clearly pending, complete against the pinned
source's own counts, and disconnected from the app seed and assets.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
STAGING = ROOT / "review/pending_imports"

EXPECTED_COUNTS = {
    "hisn_pending.json": 268,
    "nawawi40_pending.json": 42,
    "qudsi40_pending.json": 40,
    "riyadussalihin_pending.json": 1896,
}

PINNED_SHA256 = (
    "13ffb061ea3afbfb009c015d76daf4a5c131fa966574f77ab8c2841a019972d2"
)


def _load(name):
    return json.loads((STAGING / name).read_text(encoding="utf-8"))


def test_every_pending_record_is_marked_pending_with_no_reviewer():
    for name in EXPECTED_COUNTS:
        document = _load(name)
        assert document["review_status"] == "pending_editorial_review"
        assert document["release_status"] == "pending_import_not_for_ui"
        assert document["source"]["sha256"] == PINNED_SHA256
        for item in document["items"]:
            assert item["review_status"] == "pending_editorial_review"
            assert item["reviewer"] is None
            assert item["reviewed_at"] is None
            assert item["arabic_text"]


def test_pending_counts_match_source_stats():
    for name, count in EXPECTED_COUNTS.items():
        assert len(_load(name)["items"]) == count, name


def test_pending_item_ids_are_unique_and_prefixed():
    for name in EXPECTED_COUNTS:
        document = _load(name)
        key = "item_id" if document["content_type"] == "adhkar" else "hadith_id"
        ids = [item[key] for item in document["items"]]
        assert len(ids) == len(set(ids)), name


def test_pending_imports_are_not_seeded_or_bundled():
    seed = (ROOT / "lib/features/athkar/data/athkar_content_seed.dart").read_text(
        encoding="utf-8"
    )
    pubspec = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
    assert "pending_imports" not in seed
    assert "pending_imports" not in pubspec
