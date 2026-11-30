#!/usr/bin/env python3
"""Download and prepare fixed-page PNG assets from the official KFGQPC Hafs archive.

The downloader uses only the publisher's official URL. The script verifies the
published archive SHA-256, requires one numbered Illustrator file per page,
renders all 604 pages with Inkscape, and writes a pending checksum report.
It never marks a Mushaf bundle approved.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import shutil
import subprocess
import sys
import urllib.request
import zipfile
from pathlib import Path

OFFICIAL_URL = "https://dm.qurancomplex.gov.sa/Download/1441-AI-hafs.zip"
OFFICIAL_SHA256 = "280c5d71ca16aaee b3a343be1b92c76fa6df71d0671e202c026fde12402d9eef".replace(" ", "")
EXPECTED_PAGES = 604
PAGE_PATTERN = re.compile(r"^(?P<page>\d{3}).*\.ai$", re.IGNORECASE)


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def download_official_archive(destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    temporary = destination.with_suffix(destination.suffix + ".part")
    request = urllib.request.Request(
        OFFICIAL_URL,
        headers={"User-Agent": "Thakkirni-Mushaf-Asset-Preparation/1.0"},
    )
    print(f"Downloading official publisher archive: {OFFICIAL_URL}")
    try:
        with urllib.request.urlopen(request, timeout=120) as response, temporary.open("wb") as output:
            while True:
                chunk = response.read(1024 * 1024)
                if not chunk:
                    break
                output.write(chunk)
        temporary.replace(destination)
    except Exception:
        temporary.unlink(missing_ok=True)
        raise


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "archive",
        nargs="?",
        type=Path,
        help="Existing archive downloaded directly from the official KFGQPC page",
    )
    parser.add_argument(
        "--download-official",
        action="store_true",
        help="Download the archive from the official publisher URL into assets/mushaf_madinah/source/",
    )
    parser.add_argument(
        "--expected-sha256",
        default=OFFICIAL_SHA256,
        help="Current SHA-256 published by the official download portal (defaults to its verified value)",
    )
    parser.add_argument("--output", type=Path, default=Path("assets/mushaf_madinah/pages"))
    parser.add_argument("--inkscape", default="inkscape", help="Inkscape executable")
    parser.add_argument("--height", type=int, default=2400, help="PNG output height in pixels")
    args = parser.parse_args()

    if args.download_official and args.archive:
        parser.error("Pass either an archive path or --download-official, not both")
    if not args.download_official and not args.archive:
        parser.error("Provide an archive path or use --download-official")

    archive_path = args.archive
    if args.download_official:
        archive_path = Path("assets/mushaf_madinah/source/1441-AI-hafs.zip")
        try:
            download_official_archive(archive_path)
        except Exception as exc:
            print(f"DOWNLOAD FAILED: {exc}", file=sys.stderr)
            return 3

    assert archive_path is not None
    if not archive_path.is_file():
        parser.error(f"Archive does not exist: {archive_path}")
    if args.height < 1000:
        parser.error("--height must be at least 1000 pixels")

    expected_hash = args.expected_sha256.strip().lower()
    if not re.fullmatch(r"[0-9a-f]{64}", expected_hash):
        parser.error("--expected-sha256 must be exactly 64 hexadecimal characters")

    actual_hash = sha256_file(archive_path).lower()
    print(f"Archive SHA-256: {actual_hash}")
    if actual_hash != expected_hash:
        print("BLOCKED: archive hash does not match the official publisher checksum.", file=sys.stderr)
        return 2

    try:
        inkscape = shutil.which(args.inkscape)
        if not inkscape:
            raise FileNotFoundError(f"Inkscape executable not found: {args.inkscape}")

        with zipfile.ZipFile(archive_path) as archive:
            candidates: dict[int, str] = {}
            for name in archive.namelist():
                base = Path(name).name
                match = PAGE_PATTERN.fullmatch(base)
                if not match:
                    continue
                page_number = int(match.group("page"))
                if 1 <= page_number <= EXPECTED_PAGES:
                    if page_number in candidates:
                        raise ValueError(
                            f"Duplicate AI file for page {page_number}: "
                            f"{candidates[page_number]} and {name}"
                        )
                    candidates[page_number] = name

            expected = set(range(1, EXPECTED_PAGES + 1))
            found = set(candidates)
            if found != expected:
                missing = sorted(expected - found)
                raise ValueError(
                    f"Expected exactly pages 001-604; missing={missing[:20]}"
                )

            args.output.mkdir(parents=True, exist_ok=True)
            report = []
            for page_number in range(1, EXPECTED_PAGES + 1):
                source_name = candidates[page_number]
                source_path = args.output / f".source-{page_number:03d}.ai"
                target_path = args.output / f"{page_number:03d}.png"
                with archive.open(source_name) as src, source_path.open("wb") as dst:
                    shutil.copyfileobj(src, dst)

                command = [
                    inkscape,
                    str(source_path),
                    f"--export-filename={target_path}",
                    f"--export-height={args.height}",
                    "--export-area-drawing",
                ]
                subprocess.run(
                    command,
                    check=True,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                )
                source_path.unlink(missing_ok=True)
                if not target_path.is_file() or target_path.stat().st_size == 0:
                    raise RuntimeError(f"Inkscape produced no output for page {page_number}")
                with target_path.open("rb") as image_file:
                    if image_file.read(8) != b"\x89PNG\r\n\x1a\n":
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
        report_path.write_text(
            json.dumps({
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
            }, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        print(f"PASS: rendered {len(report)} pages.")
        print(f"Pending checksum report: {report_path}")
        print(
            "NOT APPROVED: compare all pages with publisher references and complete "
            "qualified Quranic/editorial review before creating manifest.json."
        )
        return 0
    except (
        zipfile.BadZipFile,
        OSError,
        ValueError,
        subprocess.CalledProcessError,
        RuntimeError,
    ) as exc:
        print(f"BLOCKED: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
