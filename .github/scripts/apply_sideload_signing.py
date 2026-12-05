#!/usr/bin/env python3
"""Sign every CI build (debug and release) with ONE fixed sideload keystore.

Why: CI creates a fresh random debug key on every run, so Android refuses to
install a new build over the old one and the user must uninstall (losing app
data). With one fixed key, updates install over the old app.

The keystore is committed on purpose and is NOT secret. It is for a personal,
sideloaded app only. Do not use it for Google Play or anywhere trust matters.
Run from the Flutter project dir (project/) after the Android scaffolding exists.
"""
import re
from pathlib import Path

kts = Path("android/app/build.gradle.kts")
groovy = Path("android/app/build.gradle")
KEYSTORE = "thakkirni-sideload.jks"  # relative to android/app
PASS = "thakkirni-sideload"
ALIAS = "thakkirni"

if kts.is_file():
    p = kts
    s = p.read_text(encoding="utf-8")
    if "sideload" not in s:
        block = (
            "\n    signingConfigs {\n"
            '        create("sideload") {\n'
            f'            storeFile = file("{KEYSTORE}")\n'
            f'            storePassword = "{PASS}"\n'
            f'            keyAlias = "{ALIAS}"\n'
            f'            keyPassword = "{PASS}"\n'
            "        }\n    }\n"
        )
        s, n = re.subn(r"(\nandroid\s*\{)", lambda m: m.group(1) + block, s, count=1)
        if n != 1:
            raise SystemExit("android { block not found in build.gradle.kts")
        s = s.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("sideload")')
        if 'getByName("sideload")' not in s:
            raise SystemExit("release signingConfig line not found")
        s, n = re.subn(r"(buildTypes\s*\{)", lambda m: m.group(1) + '\n        getByName("debug") {\n            signingConfig = signingConfigs.getByName("sideload")\n        }', s, count=1)
        if n != 1:
            raise SystemExit("buildTypes block not found")
elif groovy.is_file():
    p = groovy
    s = p.read_text(encoding="utf-8")
    if "sideload" not in s:
        block = (
            "\n    signingConfigs {\n"
            "        sideload {\n"
            f"            storeFile file('{KEYSTORE}')\n"
            f"            storePassword '{PASS}'\n"
            f"            keyAlias '{ALIAS}'\n"
            f"            keyPassword '{PASS}'\n"
            "        }\n    }\n"
        )
        s, n = re.subn(r"(\nandroid\s*\{)", lambda m: m.group(1) + block, s, count=1)
        if n != 1:
            raise SystemExit("android { block not found in build.gradle")
        s = s.replace("signingConfig signingConfigs.debug", "signingConfig signingConfigs.sideload")
        s, n = re.subn(r"(buildTypes\s*\{)", lambda m: m.group(1) + "\n        debug {\n            signingConfig signingConfigs.sideload\n        }", s, count=1)
        if n != 1:
            raise SystemExit("buildTypes block not found")
else:
    raise SystemExit("Android app Gradle build file is missing")
p.write_text(s, encoding="utf-8")
print("Sideload signing applied to", p)
