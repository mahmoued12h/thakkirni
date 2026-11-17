#!/usr/bin/env python3
"""Fail-closed release audit for Thakkirni's bundled religious content.

This is a technical evidence gate, not a fatwa or a substitute for scholarly
review. It never edits Quran text, manifests, or approval statuses.
"""
from __future__ import annotations

import hashlib
import json
import re
import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "assets" / "data"
BATCHES = [DATA / f"approved_religious_content_batch_{i:03d}.json" for i in (1, 2, 3)]
FONT_ARCHIVE = ROOT.parent / "Hafs_20.zip"
EXPECTED_FONT_SHA256 = "27a0727ef2f644da13b5b254befb85a7f3539d095a94caaceea2079cf5d7be5a"
EXPECTED_SURAH_COUNTS = [7,286,200,176,120,165,206,75,129,109,123,111,43,52,99,128,111,110,98,135,112,78,118,64,77,227,93,88,69,60,34,30,73,54,45,83,182,88,75,85,54,53,89,59,37,35,38,29,18,45,60,49,62,55,78,96,29,22,24,13,14,11,11,18,12,12,30,52,52,44,28,28,20,56,40,31,50,40,46,42,29,19,36,25,22,17,19,26,30,20,15,21,11,8,8,19,5,8,8,11,11,8,3,9,5,4,7,3,6,3,5,4,5,6]
PLACEHOLDERS = {"مراجعة مطابقة النص والمرجع", "مطابقة النص مع متن الكتاب وحواشي التخريج", "مراجعة", "review", "editorial review", "unknown", "pending"}

def load_json(path: Path, blockers: list[str]) -> dict | None:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        blockers.append(f"Missing required file: {path.relative_to(ROOT)}")
    except (UnicodeDecodeError, json.JSONDecodeError) as exc:
        blockers.append(f"Invalid JSON in {path.relative_to(ROOT)}: {exc}")
    return None

def named_reviewer(value: object) -> bool:
    if not isinstance(value, str):
        return False
    name = " ".join(value.split()).casefold()
    return bool(name) and name not in PLACEHOLDERS and not any(
        token in name for token in ("مراجعة", "review", "pending", "unknown", "غير محدد")
    )

def lname(tag: str) -> str:
    return tag.rsplit("}", 1)[-1].lower()

def audit_quran(blockers: list[str]) -> None:
    manifest = load_json(DATA / "tanzil_manifest.json", blockers)
    text_path, meta_path = DATA / "tanzil_uthmani_v1_1.xml", DATA / "tanzil_quran_metadata.xml"
    if manifest is None:
        return
    if not text_path.is_file() or not meta_path.is_file():
        blockers.append("The complete Tanzil text and matching metadata XML must both be bundled.")
        return
    raw, meta = text_path.read_bytes(), meta_path.read_bytes()
    if hashlib.sha256(raw).hexdigest() != manifest.get("raw_xml_sha256"):
        blockers.append("Tanzil raw XML SHA-256 does not match its manifest.")
    if hashlib.sha256(meta).hexdigest() != manifest.get("metadata_sha256"):
        blockers.append("Tanzil metadata SHA-256 does not match its manifest.")
    try:
        root = ET.fromstring(raw)
        surahs = [n for n in root.iter() if lname(n.tag) in {"sura", "surah"}]
        counts, lines, total = [], [], 0
        for expected_s, surah in enumerate(surahs, 1):
            number = int(surah.attrib.get("index") or surah.attrib.get("number") or expected_s)
            if number != expected_s:
                raise ValueError(f"Surah order mismatch at {expected_s}.")
            ayahs = [n for n in surah if lname(n.tag) in {"aya", "ayah"}]
            if not ayahs:
                ayahs = [n for n in surah.iter() if lname(n.tag) in {"aya", "ayah"}]
            counts.append(len(ayahs))
            for expected_a, ayah in enumerate(ayahs, 1):
                number_a = int(ayah.attrib.get("index") or ayah.attrib.get("number") or expected_a)
                text = ayah.attrib.get("text")
                if number_a != expected_a or not text:
                    raise ValueError(f"Invalid/empty ayah at {number}:{expected_a}.")
                total += 1
                lines.append(f"{total}\t{number}:{number_a}\t{text}")
        digest = hashlib.sha256("\n".join(lines).encode("utf-8")).hexdigest()
        if len(surahs) != 114 or total != 6236 or counts != EXPECTED_SURAH_COUNTS:
            blockers.append(f"Tanzil structure mismatch: {len(surahs)} surahs, {total} ayahs.")
        if digest != manifest.get("canonical_ayah_sha256"):
            blockers.append("Canonical Quran text SHA-256 does not match its manifest.")
    except (ET.ParseError, ValueError, TypeError) as exc:
        blockers.append(f"Could not validate Tanzil Quran XML: {exc}")
    try:
        mr = ET.fromstring(meta)
        pages = [n for n in mr.iter() if lname(n.tag) == "page"]
        juzs = [n for n in mr.iter() if lname(n.tag) == "juz"]
        if len(pages) != 604 or len(juzs) != 30:
            blockers.append(f"Mushaf metadata must contain 604 pages and 30 juz; found {len(pages)} and {len(juzs)}.")
    except ET.ParseError as exc:
        blockers.append(f"Invalid Tanzil metadata XML: {exc}")
    if manifest.get("editor_reviewed") is not True:
        blockers.append("Quran editorial approval is not recorded.")
    if not named_reviewer(manifest.get("reviewer")):
        blockers.append("Quran manifest needs the real name of its qualified reviewer.")
    if not manifest.get("reviewer_qualification") or not manifest.get("review_date"):
        blockers.append("Quran approval must record reviewer_qualification and review_date.")

def audit_font(blockers: list[str]) -> None:
    if not FONT_ARCHIVE.is_file():
        blockers.append("Missing Hafs_20.zip at repository root.")
        return
    try:
        with zipfile.ZipFile(FONT_ARCHIVE) as archive:
            font = archive.read("Hafs_20.ttf")
        digest = hashlib.sha256(font).hexdigest()
        if digest != EXPECTED_FONT_SHA256:
            blockers.append(f"Hafs_20.ttf checksum mismatch: {digest}")
    except (KeyError, zipfile.BadZipFile, OSError) as exc:
        blockers.append(f"Could not extract/verify Hafs_20.ttf: {exc}")

def audit_candidate_review(blockers: list[str]) -> None:
    review = load_json(DATA / "ATHKAR_CONTENT_REVIEW.json", blockers)
    if review is None:
        return
    if review.get("release_status") != "approved_for_public_release":
        blockers.append("ATHKAR_CONTENT_REVIEW.json is not approved for public release.")
    for item in review.get("entries", []):
        if item.get("status") != "approved":
            blockers.append(f"Candidate {item.get('id', '<unknown>')} is not editorially approved.")
        payload = item.get("text_payload_in_app")
        if not isinstance(payload, str) or not payload.strip() or payload.startswith("not_found"):
            blockers.append(f"Candidate {item.get('id', '<unknown>')} has no exact Arabic app-text payload.")
    if review.get("review_audit", {}).get("publication_decision") != "approved_for_public_release":
        blockers.append("Candidate review audit has no final public-release decision.")

def audit_batches(blockers: list[str]) -> tuple[int, int]:
    athkar_count = hadith_count = 0
    for path in BATCHES:
        batch = load_json(path, blockers)
        if batch is None:
            continue
        label = path.name
        if batch.get("release_status") != "approved_source_checked":
            blockers.append(f"{label}: release_status is not approved_source_checked.")
        approval = batch.get("editorial_approval")
        if not isinstance(approval, dict):
            blockers.append(f"{label}: missing editorial_approval with reviewer identity and qualification.")
        else:
            if not named_reviewer(approval.get("reviewer_name")):
                blockers.append(f"{label}: reviewer_name is missing or generic.")
            if not approval.get("reviewer_qualification") or not approval.get("review_date"):
                blockers.append(f"{label}: reviewer qualification/date is missing.")
        source_ids = set()
        for source in batch.get("sources", []):
            sid = source.get("source_id")
            if not sid:
                blockers.append(f"{label}: source record has no source_id.")
                continue
            source_ids.add(sid)
            if source.get("verification_status") != "approved":
                blockers.append(f"{label}: source {sid} is not approved.")
            if not named_reviewer(source.get("reviewer")):
                blockers.append(f"{label}: source {sid} has a generic/unidentified reviewer.")
            if not re.fullmatch(r"[0-9a-f]{64}", str(source.get("sha256", ""))):
                blockers.append(f"{label}: source {sid} has no valid 64-character SHA-256.")
        for key, required in (
            ("athkar", ("item_id", "arabic_text", "source_reference", "source_id")),
            ("hadiths", ("hadith_id", "arabic_text", "narrator", "collection_reference", "grade", "source_id")),
        ):
            for item in batch.get(key, []):
                if any(not str(item.get(field, "")).strip() for field in required):
                    blockers.append(f"{label}: {key} record is missing required text/attribution.")
                if item.get("source_id") not in source_ids:
                    blockers.append(f"{label}: {key} record references an unregistered source.")
                if key == "athkar":
                    if not isinstance(item.get("repeat_count"), int) or item["repeat_count"] < 1:
                        blockers.append(f"{label}: athkar {item.get('item_id')} has invalid repeat_count.")
                    athkar_count += 1
                else:
                    hadith_count += 1
    return athkar_count, hadith_count

def main() -> int:
    blockers: list[str] = []
    audit_quran(blockers)
    audit_font(blockers)
    audit_candidate_review(blockers)
    athkar, hadiths = audit_batches(blockers)
    print("THAKKIRNI RELEASE READINESS AUDIT")
    print(f"Curated records inspected: {athkar} adhkar/duas, {hadiths} hadith records.")
    if blockers:
        print(f"BLOCKED: {len(blockers)} release requirement(s) remain open.")
        for index, issue in enumerate(blockers, 1):
            print(f"{index}. {issue}")
        print("No Quran text, religious text, or approval status was modified.")
        return 1
    print("PASS: automated evidence gates passed. Physical-device QA and final qualified editorial sign-off remain mandatory.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
