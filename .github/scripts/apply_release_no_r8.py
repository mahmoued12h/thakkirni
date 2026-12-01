#!/usr/bin/env python3
"""Turn code shrinking (R8) off for release and add keep rules as a second guard.

flutter_local_notifications reads its saved schedule with Gson + TypeToken.
R8 strips the generic signatures, so cancel()/schedule crash in release builds.
Run from project/ after the Android scaffolding exists and signing was applied.
"""
import re
from pathlib import Path

kts = Path("android/app/build.gradle.kts")
groovy = Path("android/app/build.gradle")
rules = Path("android/app/proguard-rules.pro")
rules.write_text(
    "-keepattributes Signature,InnerClasses,EnclosingMethod,*Annotation*\n"
    "-keep class com.dexterous.flutterlocalnotifications.** { *; }\n"
    "-keep class com.google.gson.** { *; }\n"
    "-keep class * extends com.google.gson.reflect.TypeToken { *; }\n"
    "-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken\n"
    "-dontwarn com.google.gson.**\n",
    encoding="utf-8")

if kts.is_file():
    p = kts
    s = p.read_text(encoding="utf-8")
    if "isMinifyEnabled" not in s:
        add = ('\n            isMinifyEnabled = false\n            isShrinkResources = false\n'
               '            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")')
        s, n = re.subn(r'(getByName\("release"\)\s*\{|release\s*\{)', lambda m: m.group(1) + add, s, count=1)
        if n != 1:
            raise SystemExit("release block not found in build.gradle.kts")
elif groovy.is_file():
    p = groovy
    s = p.read_text(encoding="utf-8")
    if "minifyEnabled" not in s:
        add = ("\n            minifyEnabled false\n            shrinkResources false\n"
               "            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'")
        s, n = re.subn(r'(release\s*\{)', lambda m: m.group(1) + add, s, count=1)
        if n != 1:
            raise SystemExit("release block not found in build.gradle")
else:
    raise SystemExit("Android app Gradle build file is missing")
p.write_text(s, encoding="utf-8")
print("Release R8 disabled in", p)
