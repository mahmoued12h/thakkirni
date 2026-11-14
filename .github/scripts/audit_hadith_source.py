#!/usr/bin/env python3
"""Fetch and integrity-check the pinned Arabic hadith source archive.

The upstream archive is never committed or redistributed by this workflow.
Only a metadata-only audit manifest is emitted as a CI artifact.
"""
from __future__ import annotations
import hashlib, json, re, urllib.request, zipfile
from pathlib import Path, PurePosixPath

URL = "https://github.com/Jaguar16/open-hadith-data/releases/download/v1.1.0/collections-json.zip"
EXPECTED = "13ffb061ea3afbfb009c015d76daf4a5c131fa966574f77ab8c2841a019972d2"
ARCHIVE = Path("/tmp/thakkirni-collections-json.zip")
OUT = Path("project/build/hadith-source-audit.json")
EXPECTED_IDS = {
    "bukhari", "muslim", "abudawud", "tirmidhi", "nasai", "ibnmajah",
    "malik", "riyadussalihin", "nawawi", "hisn"
}

def fail(message: str) -> None:
    raise SystemExit(message)

def walk_records(value):
    if isinstance(value, dict):
        if any(k in value for k in ("matn_ar", "text_ar")):
            yield value
        for child in value.values():
            yield from walk_records(child)
    elif isinstance(value, list):
        for child in value:
            yield from walk_records(child)

def main():
    ARCHIVE.parent.mkdir(parents=True, exist_ok=True)
    request = urllib.request.Request(URL, headers={"User-Agent": "Thakkirni-source-audit/1.0"})
    with urllib.request.urlopen(request, timeout=90) as response, ARCHIVE.open("wb") as target:
        while chunk := response.read(1024 * 1024):
            target.write(chunk)
    digest = hashlib.sha256(ARCHIVE.read_bytes()).hexdigest()
    if digest != EXPECTED:
        fail(f"Source archive SHA-256 mismatch: expected {EXPECTED}, got {digest}")

    inventory, seen_ids, total_records = [], set(), 0
    with zipfile.ZipFile(ARCHIVE) as archive:
        for info in archive.infolist():
            path = PurePosixPath(info.filename)
            if path.is_absolute() or ".." in path.parts:
                fail(f"Unsafe archive path: {info.filename}")
            if info.is_dir() or not info.filename.lower().endswith(".json"):
                continue
            raw = archive.read(info)
            try:
                payload = json.loads(raw.decode("utf-8-sig"))
            except Exception as exc:
                fail(f"Invalid UTF-8 JSON in {info.filename}: {exc}")
            records = list(walk_records(payload))
            total_records += len(records)
            stem = re.sub(r"[^a-z0-9]", "", path.stem.lower())
            seen_ids.add(stem)
            inventory.append({
                "file": info.filename,
                "bytes": info.file_size,
                "sha256": hashlib.sha256(raw).hexdigest(),
                "arabic_record_candidates": len(records),
                "top_level_type": type(payload).__name__,
            })
    if not inventory:
        fail("No JSON collection files found in the pinned archive.")
    if total_records == 0:
        fail("No Arabic hadith/dua text fields found; upstream schema changed.")
    # Do not infer or certify religious authenticity from this automated import.
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps({
        "source": "Jaguar16/open-hadith-data",
        "release": "v1.1.0",
        "archive_url": URL,
        "archive_sha256": digest,
        "license": "CC0-1.0 structured data; Arabic text stated public domain by upstream",
        "english_translations_included": False,
        "collection_files": inventory,
        "json_file_count": len(inventory),
        "arabic_record_candidates": total_records,
        "filename_tokens_observed": sorted(seen_ids),
        "required_collection_tokens": sorted(EXPECTED_IDS),
        "editorial_status": "not_individually_reviewed",
        "warning": "Automated source integrity/schema audit only; not a hadith grading or scholarly authentication.",
    }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Verified pinned source archive: {digest}")
    print(f"JSON files: {len(inventory)}; Arabic record candidates: {total_records}")
    print(f"Metadata audit written to {OUT}")

if __name__ == "__main__":
    main()
