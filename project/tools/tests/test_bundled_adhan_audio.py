"""Integrity and attribution checks for the bundled adhan recordings."""
import hashlib
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
AUDIO = ROOT / "assets/audio"

EXPECTED = {
    "adhan_azan_andrewler.ogg": "2163ceafb8a05064a5ea5e1e0a7fac5fff958a21fcf830844d557d496b9b23c3",
    "adhan_aaqib_azeez.mp3": "0faa59e2028bbb2f60a670b53ec89ffcf628f3c195b43fb41d9bdbc99000c1b3",
}


def test_bundled_recordings_match_their_pinned_hashes():
    for name, digest in EXPECTED.items():
        data = (AUDIO / name).read_bytes()
        assert hashlib.sha256(data).hexdigest() == digest, name


def test_every_bundled_recording_is_attributed_and_licensed():
    attribution = (AUDIO / "ATTRIBUTION.md").read_text(encoding="utf-8")
    assert "creativecommons.org/licenses/by-sa/4.0/" in attribution
    for name in EXPECTED:
        assert name in attribution
        section = attribution.split(name, 1)[1]
        assert "CC BY-SA 4.0" in section
        assert "commons.wikimedia.org/wiki/File:" in section


def test_bundled_recordings_are_declared_in_the_service():
    service = (ROOT / "lib/features/prayers/data/adhan_audio_service.dart").read_text(
        encoding="utf-8"
    )
    for name in EXPECTED:
        assert f"assets/audio/{name}" in service
    # The pubspec must bundle the audio directory for setAsset() to work.
    pubspec = (ROOT / "pubspec.yaml").read_text(encoding="utf-8")
    assert re.search(r"-\s+assets/audio/", pubspec)
