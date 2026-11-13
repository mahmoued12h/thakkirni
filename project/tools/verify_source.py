#!/usr/bin/env python3
"""Verify the checked-in canonical source tree against its SHA-256 manifest."""
from __future__ import annotations

import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "SOURCE_SHA256.json"


def main() -> int:
    if not MANIFEST.is_file():
        raise SystemExit("SOURCE_SHA256.json is missing")
    expected = json.loads(MANIFEST.read_text(encoding="utf-8"))
    if not isinstance(expected, dict) or not expected:
        raise SystemExit("Source hash manifest is empty or malformed")

    errors: list[str] = []
    for relative, digest in sorted(expected.items()):
        path = ROOT / relative
        if not path.is_file():
            errors.append(f"missing: {relative}")
            continue
        actual = hashlib.sha256(path.read_bytes()).hexdigest()
        if actual != digest:
            errors.append(f"hash mismatch: {relative}")

    tracked = {
        str(path.relative_to(ROOT))
        for path in ROOT.rglob("*")
        if path.is_file()
        and path != MANIFEST
        and not ({".dart_tool", "build", ".git", "__pycache__", ".pytest_cache"} & set(path.parts))
        and path.suffix not in {".pyc", ".pyo"}
    }
    untracked = sorted(tracked - set(expected))
    if untracked:
        errors.extend(f"untracked source file: {name}" for name in untracked)

    if errors:
        raise SystemExit("Source integrity verification failed:\n- " + "\n- ".join(errors))
    print(f"Verified {len(expected)} canonical source files.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
