#!/usr/bin/env python3
"""Fetch and integrity-check the pinned Arabic hadith source archive.

The upstream archive is never committed or redistributed by this workflow.
Only a metadata-only audit manifest is emitted as a CI artifact.
"""
from __future__ import annotations

import hashlib
import json
import re
import urllib.request
import zipfile
from pathlib import Path, PurePosixPath

URL = "https://github.com/Jaguar16/open-hadith-data/releases/download/v1.1.0/collections-json.zip"
EXPECTED = "13ffb061ea3afbfb009c015d76daf4a5c131fa966574f77ab8c2841a019972d2"
ARCHIVE = Path("/tmp/thakkirni-collections-json.zip")
OUT = Path("project/build/hadith-source-audit.json")

# Explicit source filename mapping. In particular, the source calls the
# Forty Hadith collection "nawawi40.json", not "nawawi.json".
REQUIRED_FILES = {
    "bukhari": {"bukhari"},
    "muslim": {"muslim"},
    "hisn": {"hisn"},
    "abudawud": {"abudawud", "abu_dawud", "sunan_abi_dawud"},
    "tirmidhi": {"tirmidhi", "jami_at_tirmidhi"},
    "nasai": {"nasai", "nasa_i", "sunan_an_nasai"},
    "ibnmajah": {"ibnmajah", "ibn_majah"},
    "malik": {"malik", "muwatta_malik"},
    "riyadussalihin": {"riyadussalihin", "riyad_as_salihin"},
    "nawawi": {"nawawi40", "nawawi_40", "forty_hadith_nawawi"},
}


def fail(message: str) -> None:
    raise SystemExit(message)


def normalized_stem(filename: str) -> str:
    return re.sub(r"[^a-z0-9]", "", PurePosixPath(filename).stem.lower())


def collection_id(stem: str) -> str | None:
    for collection, aliases in REQUIRED_FILES.items():
        if stem in {normalized_stem(alias) for alias in aliases}:
            return collection
    return None


def walk_records(value):
    if isinstance(value, dict):
        if "matn_ar" in value or "text_ar" in value:
            yield value
        for child in value.values():
            yield from walk_records(child)
    elif isinstance(value, list):
        for child in value:
            yield from walk_records(child)


def arabic_text(record: dict) -> str | None:
    for key in ("matn_ar", "text_ar"):
        value = record.get(key)
        if isinstance(value, str) and value.strip():
            return value
    return None


def main():
    ARCHIVE.parent.mkdir(parents=True, exist_ok=True)
    request = urllib.request.Request(
        URL, headers={"User-Agent": "Thakkirni-source-audit/1.0"}
    )
    with urllib.request.urlopen(request, timeout=90) as response, ARCHIVE.open("wb") as target:
        while chunk := response.read(1024 * 1024):
            target.write(chunk)

    digest = hashlib.sha256(ARCHIVE.read_bytes()).hexdigest()
    if digest != EXPECTED:
        fail(f"Source archive SHA-256 mismatch: expected {EXPECTED}, got {digest}")

    inventory = []
    mapped_files: dict[str, list[str]] = {key: [] for key in REQUIRED_FILES}
    total_candidates = 0
    total_nonempty_arabic = 0
    total_empty_or_invalid_arabic = 0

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
            valid_count = sum(arabic_text(record) is not None for record in records)
            invalid_count = len(records) - valid_count
            total_candidates += len(records)
            total_nonempty_arabic += valid_count
            total_empty_or_invalid_arabic += invalid_count

            stem = normalized_stem(info.filename)
            mapped = collection_id(stem)
            if mapped:
                mapped_files[mapped].append(info.filename)

            inventory.append({
                "file": info.filename,
                "collection_id": mapped,
                "bytes": info.file_size,
                "sha256": hashlib.sha256(raw).hexdigest(),
                "record_candidates": len(records),
                "nonempty_arabic_text_records": valid_count,
                "empty_or_invalid_arabic_text_records": invalid_count,
                "top_level_type": type(payload).__name__,
            })

    if not inventory:
        fail("No JSON collection files found in the pinned archive.")

    missing = [key for key, files in mapped_files.items() if not files]
    ambiguous = {key: files for key, files in mapped_files.items() if len(files) > 1}
    if missing:
        fail(f"Required collection files missing: {', '.join(sorted(missing))}")
    if ambiguous:
        fail(f"More than one source file maps to a required collection: {ambiguous}")

    zero_text = [
        item["file"] for item in inventory
        if item["collection_id"] and item["nonempty_arabic_text_records"] == 0
    ]
    if zero_text:
        fail(f"Required collections contain no non-empty Arabic text records: {zero_text}")
    if total_candidates == 0 or total_nonempty_arabic == 0:
        fail("No non-empty Arabic hadith/dua text fields found; upstream schema changed.")

    OUT.parent.mkdir(parents=True, exist_ok=True)
    report = {
        "source": "Jaguar16/open-hadith-data",
        "release": "v1.1.0",
        "archive_url": URL,
        "archive_sha256": digest,
        "license": "CC0-1.0 structured data; Arabic text stated public domain by upstream",
        "english_translations_included": False,
        "collection_file_mapping": {key: files[0] for key, files in mapped_files.items()},
        "collection_files": inventory,
        "json_file_count": len(inventory),
        "record_candidates": total_candidates,
        "nonempty_arabic_text_records": total_nonempty_arabic,
        "empty_or_invalid_arabic_text_records": total_empty_or_invalid_arabic,
        "required_collection_ids": sorted(REQUIRED_FILES),
        "required_collection_count": len(REQUIRED_FILES),
        "required_collection_files_verified": True,
        "editorial_status": "not_individually_reviewed",
        "warning": (
            "Automated integrity, filename mapping, and text-field audit only; "
            "not a hadith grading or scholarly authentication."
        ),
    }
    OUT.write_text(
        json.dumps(report, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Verified pinned source archive: {digest}")
    print(f"JSON files: {len(inventory)}; record candidates: {total_candidates}")
    print(
        f"Non-empty Arabic text records: {total_nonempty_arabic}; "
        f"empty/invalid: {total_empty_or_invalid_arabic}"
    )
    print(f"Required collection files mapped: {len(REQUIRED_FILES)}/{len(REQUIRED_FILES)}")
    print(f"Metadata audit written to {OUT}")


if __name__ == "__main__":
    main()
