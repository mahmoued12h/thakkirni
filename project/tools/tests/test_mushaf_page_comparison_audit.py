import json
import xml.etree.ElementTree as ET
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
    root = ET.parse(METADATA).getroot()
    pages = [int(node.attrib["index"]) for node in root.iter("page")]
    juz = [int(node.attrib["index"]) for node in root.iter("juz")]
    assert manifest["source"] == "Tanzil Project"
    assert manifest["edition"] == "Uthmani, Version 1.1"
    assert pages == list(range(1, 605))
    assert juz == list(range(1, 31))


def test_competitor_review_does_not_claim_unverified_page_facsimiles():
    data = json.loads(REPORT.read_text(encoding="utf-8"))
    apps = {app["name"]: app for app in data["competitor_review"]["apps"]}
    assert len(apps) == 3
    assert "does not explicitly establish" in apps["Quran Majeed"]["page_fidelity_evidence"]
    assert "does not explicitly establish" in apps["Ayah: Quran App"]["page_fidelity_evidence"]


def test_quran_reader_displays_required_tanzil_attribution_and_link():
    screen = (ROOT / "lib/features/quran/presentation/quran_screen.dart").read_text(encoding="utf-8")
    pubspec = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
    assert "مصدر نص القرآن" in screen
    assert "مشروع تنزيل" in screen
    assert "https://tanzil.net" in screen
    assert "url_launcher:" in pubspec
