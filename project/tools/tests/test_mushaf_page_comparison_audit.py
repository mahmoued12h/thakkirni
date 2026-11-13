import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REPORT = ROOT / "assets/data/MUSHAF_PAGE_COMPARISON_AUDIT.json"


def test_mushaf_page_comparison_records_all_detected_page_start_differences():
    data = json.loads(REPORT.read_text(encoding="utf-8"))
    assert data["status"] == "comparison_complete_review_only"
    assert data["total_pages_compared"] == 604
    assert data["exact_start_matches"] == 579
    assert data["start_mismatches"] == 25
    assert len(data["mismatches"]) == 25
    assert data["reference_source"]["provenance"].startswith("community-maintained mirror")


def test_competitor_review_does_not_claim_unverified_page_facsimiles():
    data = json.loads(REPORT.read_text(encoding="utf-8"))
    apps = {app["name"]: app for app in data["competitor_review"]["apps"]}
    assert len(apps) == 3
    assert "not explicitly" in apps["Quran Majeed"]["comparison"] or "not established" in apps["Quran Majeed"]["comparison"]
    assert "not explicitly" in apps["Ayah"]["page_display"] or "not established" in apps["Ayah"]["comparison"]
