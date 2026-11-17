#!/usr/bin/env python3
"""Validate the checked-in navy/petrol/turquoise/gold/ivory identity."""
from pathlib import Path

root = Path("project")
theme = root / "lib/core/theme/thakkirni_theme.dart"
logo = root / "assets/svg/thakkirni_logo.svg"
if not theme.is_file() or not logo.is_file():
    raise SystemExit("The checked-in brand theme or logo is missing.")

theme_source = theme.read_text(encoding="utf-8")
logo_source = logo.read_text(encoding="utf-8")
for token in ("0xFF0B1F3B", "0xFF0F4C5C", "0xFF1F7A7A", "0xFFD4AF37", "0xFFF8F4E8"):
    if token not in theme_source:
        raise SystemExit(f"Approved brand color missing: {token}")
for token in ("نجمة هندسية إسلامية بثمانية رؤوس", "#D4AF37", "ذَكِّرْنِي"):
    if token not in logo_source:
        raise SystemExit(f"Approved logo element missing: {token}")
print("Approved navy/petrol/turquoise/gold/ivory identity and eight-point-star logo verified.")
