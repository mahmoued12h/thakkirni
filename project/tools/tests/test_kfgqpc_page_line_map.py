import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MAP = ROOT / "assets/data/kfgqpc_hafs_v18_page_line_map_review_candidate.json"


def test_kfgqpc_hafs_page_line_map_has_complete_madinah_page_coverage():
    data = json.loads(MAP.read_text(encoding="utf-8"))
    validation = data["validation"]
    assert data["status"] == "review_candidate_not_activated"
    assert data["purpose"].startswith("Verse-key to Madinah Mushaf page")
    assert validation["rows"] == 6236
    assert validation["unique_verse_keys"] == 6236
    assert validation["pages"] == 604
    assert validation["missing_pages"] == []
    assert validation["line_range"] == [1, 15]
    assert validation["all_records_valid"] is True


def test_page_line_map_source_is_not_misrepresented_as_direct_publisher_download():
    data = json.loads(MAP.read_text(encoding="utf-8"))
    source = data["source"]
    assert source["publisher"] == "King Fahd Glorious Quran Printing Complex (KFGQPC)"
    assert source["source_type"].startswith("community-maintained mirror")
    assert "not independently verified" in source["license"]
