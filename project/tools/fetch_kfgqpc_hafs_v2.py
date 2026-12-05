#!/usr/bin/env python3
"""Download UthmanicHafs_v2-0.zip, verify it, and extract the CSV and font.

PROVISIONAL: tries the official URL first, then an unofficial mirror CDN.
The file is accepted only if its SHA-256 equals the value the Complex's
published checksums give (as recorded by the mirror index). Nothing here marks
any religious content as reviewed.

Usage (from the project folder):  python3 tools/fetch_kfgqpc_hafs_v2.py
Writes: assets/data/kfgqpc_hafs_v2/hafsData_v2-0.csv
        assets/fonts/uthmanic_hafs_v20.ttf   (copy byte-for-byte, do not edit)
"""
import hashlib, io, sys, urllib.request, zipfile
from pathlib import Path

EXPECTED_SHA256 = "a7b0e5591945712ec5e4d6142938ae4d1e9b49bdc89dff06222789bfebdfd72c"
EXPECTED_MD5 = "cf6841aea5b1d1fd70d032b43ff08278"
URLS = [
    ("official", "https://download.qurancomplex.gov.sa/resources_dev/UthmanicHafs_v2-0.zip"),
    ("unofficial-mirror", "https://cdn.quran.ws/KFGQPC/resources/quran-dev/uthmanic-hafs/UthmanicHafs_v2-0.zip"),
]

def fetch():
    for name, url in URLS:
        try:
            with urllib.request.urlopen(url, timeout=60) as r:
                data = r.read()
        except Exception as exc:
            print(f"{name}: failed ({exc})")
            continue
        ok = (hashlib.sha256(data).hexdigest() == EXPECTED_SHA256
              and hashlib.md5(data).hexdigest() == EXPECTED_MD5)
        print(f"{name}: downloaded {len(data)} bytes, checksums {'OK' if ok else 'MISMATCH'}")
        if ok:
            return name, data
    sys.exit("No source gave a file matching the published checksums.")

def main():
    source, data = fetch()
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        csv_name = next(n for n in z.namelist() if n.endswith("hafsData_v2-0.csv"))
        font_name = next(n for n in z.namelist() if n.endswith("uthmanic_hafs_v20.ttf"))
        out_csv = Path("assets/data/kfgqpc_hafs_v2/hafsData_v2-0.csv")
        out_font = Path("assets/fonts/uthmanic_hafs_v20.ttf")
        out_csv.parent.mkdir(parents=True, exist_ok=True)
        out_font.parent.mkdir(parents=True, exist_ok=True)
        out_csv.write_bytes(z.read(csv_name))
        out_font.write_bytes(z.read(font_name))
    print(f"Wrote {out_csv} and {out_font} (source: {source}).")
    if source != "official":
        print("PROVISIONAL: file came from an unofficial mirror. Re-verify against the official site when reachable.")

if __name__ == "__main__":
    main()
