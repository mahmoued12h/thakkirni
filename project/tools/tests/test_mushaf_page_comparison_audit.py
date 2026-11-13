import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REPORT = ROOT / "assets/data/MUSHAF_PAGE_COMPARISON_AUDIT.json"
MANIFEST = ROOT / "assets/data/tanzil_manifest.json"
METADATA = ROOT / "assets/data/tanzil_quran_metadata.xml"


def test_cross_edition_differences_are_not_misreported_as_app_errors():
    data = json.loads(REPORT.read_text(encoding="utf-8"))
    assert data["status"] == "corrected_source_decision_review_only"
    assert data["total_pages_compared"] == 604
    assert data["start_mismatches"] == 25
    assert "NOT confirmed errors" in data["interpretation"]
    assert data["adopted_source_decision"]["text"] == "Tanzil Uthmani Version 1.1"
    assert data["adopted_source_decision"]["page_boundaries"].startswith("The page boundaries")


def test_app_uses_complete_matching_tanzil_page_metadata():
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    xml = METADATA.read_text(encoding="utf-8")
    pages = re.findall(r'<page\\b[^>]*index="(\\d+)"[^>]*sura="(\\d+)"[^>]*aya="(\\d+)"[^>]*/>', xml)
    juz = re.findall(r'<juz\\b[^>]*index="(\\d+)"[^>]*sura="(\\d+)"[^>]*aya="(\\d+)"[^>]*/>', xml)
    assert manifest["source"] == "Tanzil Project"
    assert manifest["edition"] == "Uthmani, Version 1.1"
    assert len(pages) == 604
    assert [int(row[0]) for row in pages] == list(range(1, 605))
    assert len(juz) == 30
    assert [int(row[0]) for row in juz] == list(range(1, 31))


def test_competitor_review_does_not_claim_unverified_page_facsimiles():
    data = json.loads(REPORT.read_text(encoding="utf-8"))
    apps = {app["name"]: app for app in data["competitor_review"]["apps"]}
    assert len(apps) == 3
    assert "not established" in apps["Quran Majeed"]["comparison"]
    assert "not explicitly established" in apps["Ayah"]["page_display"]
