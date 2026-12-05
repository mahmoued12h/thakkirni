#!/usr/bin/env python3
"""Generate PENDING editorial-review imports from the pinned Open Hadith Data
release (Jaguar16/open-hadith-data v1.1.0, CC0-1.0, texts scraped from
Sunnah.com). Approved as the project's primary downloadable Arabic source in
docs/HADITH_DATABASE_SOURCE_APPROVAL.md.

Output files land in review/pending_imports/ with review_status
"pending_editorial_review" on every record. They are review staging only:
they are NOT app assets, are never seeded into the database, and must not
reach the UI until a named reviewer promotes records into an approved batch
under assets/data/.

Nothing here invents, merges, paraphrases or normalizes religious text:
Arabic fields are copied byte-for-byte, and grade/narrator fields stay null
when the source does not carry them.

Usage:
    python3 tools/import_openhadith_pending.py \
        --zip /path/to/collections-json.zip \
        --out review/pending_imports \
        --collections hisn,nawawi40,qudsi40,riyadussalihin
"""
from __future__ import annotations

import argparse
import hashlib
import json
import zipfile
from pathlib import Path

PINNED_RELEASE = {
    "dataset": "Jaguar16/open-hadith-data",
    "release": "v1.1.0",
    "asset": "collections-json.zip",
    "release_url": "https://github.com/Jaguar16/open-hadith-data/releases/tag/v1.1.0",
    "download_url": "https://github.com/Jaguar16/open-hadith-data/releases/download/v1.1.0/collections-json.zip",
    "size_bytes": 20878187,
    "sha256": "13ffb061ea3afbfb009c015d76daf4a5c131fa966574f77ab8c2841a019972d2",
    "license": "CC0-1.0 for the structured dataset; publisher states the original Arabic texts are public domain",
    "provenance": "Extracted automatically from Sunnah.com; the dataset publisher disclaims guarantees of completeness and correctness",
}

REVIEW_STATUS = "pending_editorial_review"


def _verify_zip(path: Path) -> bytes:
    raw = path.read_bytes()
    if len(raw) != PINNED_RELEASE["size_bytes"]:
        raise SystemExit(
            f"Zip size mismatch: expected {PINNED_RELEASE['size_bytes']}, got {len(raw)}"
        )
    digest = hashlib.sha256(raw).hexdigest()
    if digest != PINNED_RELEASE["sha256"]:
        raise SystemExit(
            f"Zip SHA-256 mismatch: expected {PINNED_RELEASE['sha256']}, got {digest}"
        )
    return raw


def _envelope(collection_id: str, content_type: str, collection: dict) -> dict:
    return {
        "schema_version": 1,
        "batch_id": f"pending_{collection_id}_openhadith_v110",
        "content_type": content_type,
        "release_status": "pending_import_not_for_ui",
        "review_status": REVIEW_STATUS,
        "generated_by": "tools/import_openhadith_pending.py",
        "source": PINNED_RELEASE,
        "collection": {
            "id": collection.get("id"),
            "name_ar": collection.get("name_ar"),
            "name_en": collection.get("name_en"),
            "author_ar": collection.get("author_ar"),
            "author_en": collection.get("author_en"),
        },
    }


def _hisn(payload: dict) -> dict:
    out = _envelope("hisn", "adhkar", payload["collection"])
    chapter_names = {
        c["chapter_number"]: c for c in payload.get("chapters", [])
    }
    items = []
    for dua in payload.get("duas", []):
        chapter = chapter_names.get(dua.get("chapter_number")) or {}
        items.append(
            {
                "item_id": f"hisn_{dua.get('dua_number')}",
                "category": chapter.get("name_ar"),
                "category_en": chapter.get("name_en"),
                "chapter_number": dua.get("chapter_number"),
                "arabic_text": dua.get("text_ar"),
                "repeat_count": None,
                "virtue_text": None,
                "primary_text_source": "Sunnah.com Hisn al-Muslim via Open Hadith Data v1.1.0",
                "source_reference": dua.get("hisn_reference"),
                "source_url": dua.get("url_source"),
                "edition": "Open Hadith Data v1.1.0",
                "review_status": REVIEW_STATUS,
                "reviewer": None,
                "reviewed_at": None,
                "editorial_notes": None,
            }
        )
    out["items"] = items
    return out


def _iter_hadiths(payload: dict):
    top = payload.get("hadiths")
    if isinstance(top, list):
        yield from top
        return
    for book in payload.get("books", []):
        for hadith in book.get("hadiths", []):
            yield hadith


def _hadith_collection(collection_id: str, payload: dict) -> dict:
    out = _envelope(collection_id, "hadith", payload["collection"])
    items = []
    for hadith in _iter_hadiths(payload):
        number = str(hadith.get("hadith_number"))
        matn = hadith.get("matn_ar") or hadith.get("text_ar")
        items.append(
            {
                "hadith_id": f"{collection_id}_{number}",
                "arabic_text": matn,
                "narrator_en": hadith.get("narrator"),
                "primary_collection": (payload["collection"] or {}).get("name_ar"),
                "hadith_number": number,
                "in_book_reference": hadith.get("in_book_reference"),
                "reported_grade_ar": hadith.get("grade_ar") or None,
                "reported_grade_en": hadith.get("grade_en") or None,
                "source_grade": hadith.get("source_grade") or None,
                "primary_text_source": "Sunnah.com via Open Hadith Data v1.1.0",
                "source_url": hadith.get("url_source"),
                "edition": "Open Hadith Data v1.1.0",
                "review_status": REVIEW_STATUS,
                "reviewer": None,
                "reviewed_at": None,
                "editorial_notes": None,
            }
        )
    out["items"] = items
    return out


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--zip", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--collections", required=True)
    args = parser.parse_args()

    raw = _verify_zip(args.zip)
    staging = Path("_pending_zip.bin")
    staging.write_bytes(raw)
    try:
        with zipfile.ZipFile(staging) as bundle:
            for collection_id in [c.strip() for c in args.collections.split(",") if c.strip()]:
                payload = json.loads(bundle.read(f"{collection_id}.json"))
                if collection_id == "hisn":
                    document = _hisn(payload)
                else:
                    document = _hadith_collection(collection_id, payload)
                args.out.mkdir(parents=True, exist_ok=True)
                target = args.out / f"{collection_id}_pending.json"
                target.write_text(
                    json.dumps(document, ensure_ascii=False, indent=1) + "\n",
                    encoding="utf-8",
                )
                print(f"{target}: {len(document['items'])} pending records")
    finally:
        staging.unlink(missing_ok=True)


if __name__ == "__main__":
    main()
