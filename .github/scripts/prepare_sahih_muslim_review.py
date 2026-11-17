#!/usr/bin/env python3
"""Fetch and verify the exact pinned Arabic Sahih Muslim Git blob for offline review."""
from __future__ import annotations
import hashlib, json, subprocess, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "project" / "assets" / "data"
manifest = json.loads((ASSETS / "sahih_muslim_source_manifest.json").read_text(encoding="utf-8"))
edition = manifest["edition"]
with tempfile.TemporaryDirectory(prefix="thakkirni-muslim-") as temporary:
    repo = Path(temporary) / "source"
    subprocess.run(["git", "init", str(repo)], check=True, stdout=subprocess.DEVNULL)
    subprocess.run(["git", "-C", str(repo), "remote", "add", "origin", manifest["edition"]["repository"]], check=True)
    subprocess.run(["git", "-C", str(repo), "fetch", "--depth=1", "origin", edition["ref"]], check=True)
    raw = subprocess.check_output([
        "git", "-C", str(repo), "cat-file", "blob",
        f"FETCH_HEAD:{edition['path']}"
    ])

expected_size = edition["size_bytes"]
if len(raw) != expected_size:
    raise SystemExit(f"Source size mismatch: expected {expected_size}, got {len(raw)}")
git_blob = hashlib.sha1(b"blob " + str(len(raw)).encode() + b"\\0" + raw).hexdigest()
if git_blob != edition["git_blob_sha1"]:
    raise SystemExit(f"Git blob SHA-1 mismatch: expected {edition['git_blob_sha1']}, got {git_blob}")
payload = json.loads(raw.decode("utf-8"))
if not isinstance(payload, dict) or not isinstance(payload.get("hadiths"), list):
    raise SystemExit("Pinned Arabic edition has an unexpected schema.")
metadata = payload.get("metadata") or {}
section_names = metadata.get("sections") or metadata.get("section") or {}
records = []
seen = set()
empty = []
for row in payload["hadiths"]:
    number = row.get("hadithnumber")
    text = row.get("text")
    if not isinstance(number, int) or number <= 0 or number in seen:
        raise SystemExit(f"Invalid or duplicate hadithnumber: {number!r}")
    seen.add(number)
    if not isinstance(text, str) or not text.strip():
        empty.append(number)
        continue
    reference = row.get("reference") or {}
    book = str(reference.get("book", ""))
    section = str(section_names.get(book, section_names.get(str(book), "")))
    if not section:
        section = f"قسم المصدر {book}" if book else "غير مصنف في بيانات المصدر"
    arabic_number = row.get("arabicnumber")
    records.append({
        "hadith_id": f"sahih_muslim_api_v1_{number}",
        "hadith_number": number,
        "arabic_number": str(arabic_number) if arabic_number is not None else None,
        "arabic_text": text,
        "narrator": "غير مفصول في سجل المصدر؛ يُراجع من أصل الكتاب",
        "collection_reference": f"صحيح مسلم — {section} — رقم سجل المصدر {number}" + (f" — الرقم العربي {arabic_number}" if arabic_number is not None else ""),
        "grade": "لم تُسند درجة في سجل المصدر",
        "topic": section,
        "source_url": f"https://sunnah.com/muslim:{number}",
        "source_id": "sahih_muslim_fawaz_api_v1",
        "verification_status": "review_pending"
    })
if len(records) + len(empty) != len(payload["hadiths"]):
    raise SystemExit("Record accounting mismatch.")
if len(records) < 1000:
    raise SystemExit(f"Suspiciously small Sahih Muslim import: {len(records)} records")
digest = hashlib.sha256(raw).hexdigest()
output = {
    "schema_version": 1,
    "collection": "Sahih Muslim",
    "source": "fawazahmed0/hadith-api",
    "source_id": "sahih_muslim_fawaz_api_v1",
    "source_ref": edition["ref"],
    "source_path": edition["path"],
    "source_git_blob_sha1": git_blob,
    "source_sha256": digest,
    "source_bytes": len(raw),
    "record_count": len(records),
    "empty_text_record_numbers": empty,
    "editorial_status": "review_pending",
    "records": records
}
(ASSETS / "sahih_muslim_review.json").write_text(
    json.dumps(output, ensure_ascii=False, separators=(",", ":")) + "\\n",
    encoding="utf-8"
)
print(f"Verified pinned Sahih Muslim edition: {len(records)} Arabic records; {len(empty)} empty-text records excluded from display; SHA-256={digest}")
