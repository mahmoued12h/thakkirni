#!/usr/bin/env python3
"""Validate the checked-in emerald/gold/ivory identity without overwriting it."""
from pathlib import Path

root = Path("project")
theme = root / "lib/core/theme/thakkirni_theme.dart"
logo = root / "assets/svg/thakkirni_logo.svg"
if not theme.is_file() or not logo.is_file():
    raise SystemExit("The checked-in brand theme or logo is missing.")

theme_source = theme.read_text(encoding="utf-8")
logo_source = logo.read_text(encoding="utf-8")
for token in ("0xFF0D4A3E", "0xFFD4AF37", "0xFFFAF7F0"):
    if token not in theme_source:
        raise SystemExit(f"Approved brand color missing: {token}")
for token in ("نجمة هندسية إسلامية بثمانية رؤوس", "#D4AF37", "ذَكِّرْنِي"):
    if token not in logo_source:
        raise SystemExit(f"Approved logo element missing: {token}")
print("Approved emerald/gold/ivory identity and eight-point-star logo verified.")
