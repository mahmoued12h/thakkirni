#!/usr/bin/env python3
"""Pin generated Android Gradle tooling to a compatible, published toolchain."""
from pathlib import Path
import re

root = Path("project")
settings = root / "android/settings.gradle.kts"
wrapper = root / "android/gradle/wrapper/gradle-wrapper.properties"
if not settings.is_file() or not wrapper.is_file():
    raise SystemExit("Generated Android settings or Gradle wrapper file is missing.")

s = settings.read_text(encoding="utf-8")
s, agp_count = re.subn(
    r'(id\(["\']com\.android\.application["\']\)\s+version\s+["\'])[^"\']+(["\'])',
    r'\g<1>8.11.1\2',
    s,
    count=1,
)
if agp_count != 1:
    raise SystemExit("Could not safely identify the Android Gradle Plugin version in settings.gradle.kts.")
s, kotlin_count = re.subn(
    r'(id\(["\']org\.jetbrains\.kotlin\.android["\']\)\s+version\s+["\'])[^"\']+(["\'])',
    r'\g<1>2.2.20\2',
    s,
    count=1,
)
if kotlin_count != 1:
    raise SystemExit("Could not safely identify the Kotlin Android plugin version in settings.gradle.kts.")
settings.write_text(s, encoding="utf-8")

w = wrapper.read_text(encoding="utf-8")
w, wrapper_count = re.subn(
    r"(?m)^distributionUrl=.*gradle-[0-9.]+-(?:all|bin)\.zip$",
    "distributionUrl=https\\\\://services.gradle.org/distributions/gradle-8.14.3-all.zip",
    w,
    count=1,
)
if wrapper_count != 1:
    raise SystemExit("Could not safely identify the Gradle distribution URL.")
wrapper.write_text(w, encoding="utf-8")
print("Pinned Android Gradle Plugin 8.11.1, Kotlin 2.2.20, and Gradle 8.14.3.")
