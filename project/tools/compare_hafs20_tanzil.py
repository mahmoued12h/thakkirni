#!/usr/bin/env python3
"""Compare the bundled KFGQPC-attributed Hafs 20 text with Tanzil Uthmani v1.1.

This is a strict cross-source comparison, not an authority ranking. It performs
no Unicode normalization, mark removal, whitespace rewriting, or auto-correction.
"""
from __future__ import annotations

import csv
import json
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CSV_PATH = ROOT / "assets/data/hafs20/Quran_text.csv"
XML_PATH = ROOT / "assets/data/tanzil_uthmani_v1_1.xml"
OUT_PATH = ROOT / "build/reports/hafs20_vs_tanzil_v1_1.json"


def read_hafs20() -> dict[str, str]:
    result: dict[str, str] = {}
    with CSV_PATH.open("r", encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream)
        if reader.fieldnames != ["id", "sura", "aya", "uthmani"]:
            raise ValueError(f"Unexpected Hafs 20 CSV header: {reader.fieldnames!r}")
        for row in reader:
            key = f"{int(row['sura'])}:{int(row['aya'])}"
            if key in result:
                raise ValueError(f"Duplicate Hafs 20 verse key: {key}")
            result[key] = row["uthmani"]
    return result


def read_tanzil() -> dict[str, str]:
    root = ET.parse(XML_PATH).getroot()
    result: dict[str, str] = {}
    surahs = [node for node in root.iter()
              if node.tag.rsplit("}", 1)[-1].lower() in {"sura", "surah"}]
    for expected_surah, surah in enumerate(surahs, 1):
        surah_no = int(surah.attrib.get("index") or surah.attrib.get("number") or expected_surah)
        ayahs = [node for node in surah
                 if node.tag.rsplit("}", 1)[-1].lower() in {"aya", "ayah"}]
        if not ayahs:
            ayahs = [node for node in surah.iter()
                     if node.tag.rsplit("}", 1)[-1].lower() in {"aya", "ayah"}]
        for expected_ayah, ayah in enumerate(ayahs, 1):
            ayah_no = int(ayah.attrib.get("index") or ayah.attrib.get("number") or expected_ayah)
            key = f"{surah_no}:{ayah_no}"
            text = ayah.attrib.get("text")
            if not text or key in result:
                raise ValueError(f"Invalid or duplicate Tanzil verse: {key}")
            result[key] = text
    return result


def diff_detail(left: str, right: str) -> dict:
    limit = min(len(left), len(right))
    index = next((i for i in range(limit) if left[i] != right[i]), limit)
    def describe(value: str, at: int) -> dict:
        char = value[at] if at < len(value) else None
        return {"character": char, "codepoint": f"U+{ord(char):04X}" if char else None,
                "length": len(value)}
    return {"first_difference_index": index,
            "hafs20": describe(left, index), "tanzil": describe(right, index)}


def main() -> None:
    hafs = read_hafs20()
    tanzil = read_tanzil()
    if len(hafs) != 6236 or len(tanzil) != 6236:
        raise SystemExit(f"Expected 6236 verses in both sources; got Hafs20={len(hafs)}, Tanzil={len(tanzil)}")
    if set(hafs) != set(tanzil):
        missing_hafs = sorted(set(tanzil) - set(hafs))
        missing_tanzil = sorted(set(hafs) - set(tanzil))
        raise SystemExit(f"Verse-key mismatch. Missing Hafs20={missing_hafs[:10]}, missing Tanzil={missing_tanzil[:10]}")

    keys = sorted(hafs, key=lambda key: tuple(map(int, key.split(":"))))
    exact = [key for key in keys if hafs[key] == tanzil[key]]
    differences = [{"verse_key": key, **diff_detail(hafs[key], tanzil[key])}
                   for key in keys if hafs[key] != tanzil[key]]
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    report = {
        "comparison_method": "strict Unicode code-point equality; no normalization or correction",
        "source_a": "QuranEnc Hafs_20.zip / Quran_text.csv (KFGQPC-attributed Uthmanic Hafs v20; paired with Hafs_20.ttf)",
        "source_b": "Tanzil Project Uthmani v1.1",
        "total_verses": 6236,
        "exact_matches": len(exact),
        "different_verses": len(differences),
        "exact_match_verse_keys": exact,
        "differences": differences,
        "interpretation": "A difference is not automatically an error; editions and orthographic conventions may differ. This report is a review aid only. Never auto-edit Quran text or infer publisher approval from this comparison."
    }
    OUT_PATH.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Hafs 20 vs Tanzil exact matches: {len(exact)}/6236")
    print(f"Verses with code-point differences: {len(differences)}")
    print(f"Report written to {OUT_PATH}")


if __name__ == "__main__":
    main()
