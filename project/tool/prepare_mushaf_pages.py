#!/usr/bin/env python3
"""Prepare fixed-page PNG assets from the official KFGQPC Hafs vector archive.

This tool never downloads from mirrors and never marks a Mushaf bundle approved.
It verifies the official archive SHA-256, requires a complete 604-page Illustrator
set with one uniquely numbered AI file per page, renders each page with Inkscape,
and writes a per-page checksum report.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

OFFICIAL_URL = "https://dm.qurancomplex.gov.sa/Download/1441-AI-hafs.zip"
PAGE_PATTERN = re.compile(r"^(?P<page>\\d{3}).*\\.ai$", re.IGNORECASE)
EXPECTED_PAGES = 604


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path, help="Archive downloaded directly from the official KFGQPC page")
    parser.add_argument("--expected-sha256", required=True, help="Exact SHA-256 currently published on the official source page")
    parser.add_argument("--output", type=Path, default=Path("assets/mushaf_madinah/pages"))
    parser.add_argument("--inkscape", default="inkscape", help="Inkscape executable")
    parser.add_argument("--height", type=int, default=2400, help="PNG output height in pixels")
    args = parser.parse_args()

    if not args.archive.is_file():
        parser.error(f"Archive does not exist: {args.archive}")
    if args.height < 1000:
        parser.error("--height must be at least 1000 pixels")

    expected_hash = args.expected_sha256.strip().lower()
    if not re.fullmatch(r"[0-9a-f]{64}", expected_hash):
        parser.error("--expected-sha256 must be exactly 64 hexadecimal characters")
    actual_hash = sha256_file(args.archive).lower()
    print(f"Archive SHA-256: {actual_hash}")
    if actual_hash != expected_hash:
        print("BLOCKED: archive hash does not match the SHA-256 copied from the official publisher portal.", file=sys.stderr)
        return 2

    try:
        inkscape = shutil.which(args.inkscape)
        if not inkscape:
            raise FileNotFoundError(f"Inkscape executable not found: {args.inkscape}")

        with zipfile.ZipFile(args.archive) as archive:
            candidates: dict[int, str] = {}
            for name in archive.namelist():
                base = Path(name).name
                match = PAGE_PATTERN.fullmatch(base)
                if not match:
                    continue
                page_number = int(match.group("page"))
                if 1 <= page_number <= EXPECTED_PAGES:
                    if page_number in candidates:
                        raise ValueError(f"Duplicate AI file for page {page_number}: {candidates[page_number]} and {name}")
                    candidates[page_number] = name

            expected = set(range(1, EXPECTED_PAGES + 1))
            found = set(candidates)
            if found != expected:
                missing = sorted(expected - found)
                extra = sorted(found - expected)
                raise ValueError(f"Expected exactly pages 001-604; missing={missing[:20]}, unexpected={extra[:20]}")

            args.output.mkdir(parents=True, exist_ok=True)
            report = []
            for page_number in range(1, EXPECTED_PAGES + 1):
                source_name = candidates[page_number]
                source_path = args.output / f".source-{page_number:03d}.ai"
                target_path = args.output / f"{page_number:03d}.png"
                with archive.open(source_name) as src, source_path.open("wb") as dst:
                    shutil.copyfileobj(src, dst)

                command = [
                    inkscape, str(source_path),
                    f"--export-filename={target_path}",
                    f"--export-height={args.height}",
                    "--export-area-drawing",
                ]
                subprocess.run(command, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                source_path.unlink(missing_ok=True)
                if not target_path.is_file() or target_path.stat().st_size == 0:
                    raise RuntimeError(f"Inkscape produced no output for page {page_number}")
                with target_path.open("rb") as image_file:
                    if image_file.read(8) != b"\\x89PNG\\r\\n\\x1a\\n":
                        raise RuntimeError(f"Invalid PNG output for page {page_number}")
                report.append({
                    "number": page_number,
                    "asset": f"assets/mushaf_madinah/pages/{page_number:03d}.png",
                    "sha256": sha256_file(target_path),
                    "bytes": target_path.stat().st_size,
                })
                if page_number % 25 == 0:
                    print(f"Rendered {page_number}/{EXPECTED_PAGES}")

        report_path = args.output.parent / "page_checksums.pending.json"
        report_path.write_text(json.dumps({
            "status": "technical_render_pending_visual_review",
            "publisher": "King Fahd Glorious Quran Printing Complex",
            "edition": "Madinah Mushaf 1441H digital vector edition",
            "riwayah": "Hafs an Asim",
            "source_url": OFFICIAL_URL,
            "source_archive_sha256": actual_hash,
            "page_count": EXPECTED_PAGES,
            "render": {"engine": "Inkscape", "height_px": args.height},
            "pages": report,
            "release_approval": False,
        }, ensure_ascii=False, indent=2) + "\\n", encoding="utf-8")
        print(f"PASS: rendered {len(report)} pages.")
        print(f"Pending checksum report: {report_path}")
        print("NOT APPROVED: review every rendered page and create the app manifest only after visual/editorial checks.")
        return 0
    except (zipfile.BadZipFile, OSError, ValueError, subprocess.CalledProcessError, RuntimeError) as exc:
        print(f"BLOCKED: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
