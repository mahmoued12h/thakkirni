#!/usr/bin/env python3
"""Audit APK payload size, bundled assets, and reproducible build metadata."""
from __future__ import annotations
import argparse
import hashlib
import json
import zipfile
from collections import defaultdict
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument("--apk", required=True)
parser.add_argument("--project", default="project")
parser.add_argument("--out", default="build-reports")
args = parser.parse_args()

apk = Path(args.apk)
project = Path(args.project)
out = Path(args.out)
if not apk.is_file() or apk.stat().st_size == 0:
    raise SystemExit(f"APK missing or empty: {apk}")
out.mkdir(parents=True, exist_ok=True)

def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()

with zipfile.ZipFile(apk) as archive:
    entries = [item for item in archive.infolist() if not item.is_dir()]
    groups = defaultdict(lambda: {"files": 0, "compressed_bytes": 0, "uncompressed_bytes": 0})
    names = {item.filename for item in entries}
    for item in entries:
        name = item.filename
        if name.startswith("assets/flutter_assets/"):
            group = "flutter_assets"
        elif name.startswith("lib/"):
            group = "native_libraries"
        elif name.endswith(".dex"):
            group = "dex"
        elif name.startswith("res/") or name.startswith("resources.arsc"):
            group = "android_resources"
        elif name.startswith("META-INF/"):
            group = "metadata"
        else:
            group = "other"
        groups[group]["files"] += 1
        groups[group]["compressed_bytes"] += item.compress_size
        groups[group]["uncompressed_bytes"] += item.file_size

    asset_root = project / "assets"
    source_assets = []
    missing_assets = []
    if asset_root.exists():
        for file in sorted(
            p for p in asset_root.rglob("*")
            if p.is_file() and p.name != ".gitkeep"
        ):
            relative = file.relative_to(project).as_posix()
            apk_name = "assets/flutter_assets/" + relative
            row = {
                "path": relative,
                "bytes": file.stat().st_size,
                "sha256": sha256_file(file),
                "included_in_apk": apk_name in names,
                "apk_uncompressed_bytes": archive.getinfo(apk_name).file_size if apk_name in names else None,
            }
            source_assets.append(row)
            if apk_name not in names:
                missing_assets.append(relative)

    report = {
        "schema_version": 1,
        "apk": {
            "path": str(apk),
            "bytes": apk.stat().st_size,
            "sha256": sha256_file(apk),
            "entry_count": len(entries),
        },
        "payload_groups": dict(sorted(groups.items())),
        "source_assets": source_assets,
        "missing_assets": missing_assets,
        "checks": {
            "apk_exists": True,
            "all_project_assets_included": len(missing_assets) == 0,
        },
    }

(out / "apk-size-audit.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
with (out / "apk-size-audit.txt").open("w", encoding="utf-8") as stream:
    stream.write(f"APK bytes: {report['apk']['bytes']}\n")
    stream.write(f"APK SHA-256: {report['apk']['sha256']}\n")
    stream.write(f"APK entries: {report['apk']['entry_count']}\n\n")
    for name, values in report["payload_groups"].items():
        stream.write(f"{name}: compressed={values['compressed_bytes']} bytes; uncompressed={values['uncompressed_bytes']} bytes; files={values['files']}\n")
    stream.write(f"\nBundled source assets: {len(source_assets)}\n")
    stream.write(f"Missing from APK: {len(missing_assets)}\n")
    for name in missing_assets:
        stream.write(f"MISSING: {name}\n")

print(f"APK size audit written: {out / 'apk-size-audit.json'}")
print(f"APK SHA-256: {report['apk']['sha256']}")
print(f"Project assets: {len(source_assets)}; missing in APK: {len(missing_assets)}")
if missing_assets:
    raise SystemExit("One or more project assets are not present in the APK.")
