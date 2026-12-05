#!/usr/bin/env python3
# Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
"""Take the licence-restricted library texts out of the bundle, or put them back.

The reduced F-Droid build is compiled with --dart-define=FDROID_FLAVOUR=true,
which hides the hadith, al-Adhkar and al-Takhwif shelves in the UI. This script
also removes their files from assets/library/ so the APK carries no copy.

  python3 tools/fdroid_flavour.py strip     # delete the files listed below
  python3 tools/fdroid_flavour.py restore   # git restore assets/library/
  python3 tools/fdroid_flavour.py list      # print the ids, one per line

The list here and kFdroidExcludedLibraryIds in lib/core/config/build_flavour.dart
must stay identical; test/build_flavour_test.dart fails if they drift apart.
"""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LIBRARY = ROOT / "assets" / "library"
DATA = ROOT / "assets" / "data"

DATA_IDS = [
    "approved_religious_content_batch_001.json",
    "approved_religious_content_batch_002.json",
    "approved_religious_content_batch_003.json",
    "sahih_muslim_review.json",
    "ADHKAR_DUA_HADITH_CANDIDATES.json",
]

IDS = [
    "nawawi40",
    "qudsi40",
    "riyadussalihin",
    "takhwif",
    "hisn",
    "hisn_en",
    "adhkar_nawawi",
]


def main(argv: list[str]) -> int:
    command = argv[1] if len(argv) > 1 else ""
    if command == "list":
        print("\n".join(IDS))
        return 0
    if command == "strip":
        removed = []
        for book_id in IDS:
            path = LIBRARY / f"{book_id}.json"
            if path.exists():
                path.unlink()
                removed.append(path.name)
        for name in DATA_IDS:
            path = DATA / name
            if path.exists():
                path.unlink()
                removed.append(f"data/{name}")
        print(f"removed {len(removed)}: {', '.join(removed) or 'none'}")
        return 0
    if command == "restore":
        subprocess.run(
            ["git", "restore", "assets/library/", "assets/data/"], cwd=ROOT, check=True
        )
        print("restored assets/library/ and assets/data/ from git")
        return 0
    print(__doc__.strip().splitlines()[0], file=sys.stderr)
    print("usage: fdroid_flavour.py {strip|restore|list}", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
