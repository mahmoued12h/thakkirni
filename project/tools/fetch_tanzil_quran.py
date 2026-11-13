#!/usr/bin/env python3
"""Download and validate the verbatim Tanzil Uthmani XML release.

The downloaded XML is retained byte-for-byte. This script does not normalize,
rewrite, remove marks from, or otherwise edit Quran text. It only validates the
XML structure and emits a sidecar manifest. Run after reviewing Tanzil's terms.
"""
from __future__ import annotations

import hashlib
import json
import sys
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'assets' / 'data'
TEXT_DOWNLOAD_URL = 'https://tanzil.net/pub/download/index.php'
TEXT_SOURCE_URL = ('https://tanzil.net/pub/download/index.php'
                   '?quranType=uthmani&outType=xml&marks=true&sajdah=true&rub=true&tatweel=true&agree=true')
METADATA_URL = 'https://tanzil.net/res/text/metadata/quran-data.xml'
NOTICE = '''Tanzil Quran Text (Uthmani, Version 1.1)
Copyright (C) 2007-2021 Tanzil Project
License: Creative Commons Attribution 3.0

This copy of the Quran text is carefully produced, highly verified and
continuously monitored by a group of specialists in Tanzil Project.

TERMS OF USE:
- Permission is granted to copy and distribute verbatim copies of this text,
  but CHANGING IT IS NOT ALLOWED.
- This Quran text can be used in any website or application, provided that its
  source (Tanzil Project) is clearly indicated, and a link is made to tanzil.net
  to enable users to keep track of changes.
- This copyright notice shall be included in all verbatim copies of the text,
  and shall be reproduced appropriately in all files derived from or containing
  substantial portion of the text.

Please check updates at: https://tanzil.net/updates/
Source: https://tanzil.net/download/
License details: https://tanzil.net/docs/Text_License
'''


def fetch(url: str, destination: Path, form: dict[str, str] | None = None) -> bytes:
    headers = {'User-Agent': 'Thakkirni-Quran-Ingestion/1.0', 'Accept': '*/*'}
    if form:
        from urllib import parse
        data = parse.urlencode(form).encode('ascii')
        headers['Content-Type'] = 'application/x-www-form-urlencoded'
        request = urllib.request.Request(url, data=data, headers=headers, method='POST')
    else:
        request = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(request, timeout=60) as response:
        payload = response.read()
    if len(payload) < 1000:
        raise RuntimeError(f'Response from {url} is unexpectedly small ({len(payload)} bytes).')
    destination.write_bytes(payload)
    return payload


def local_name(tag: str) -> str:
    return tag.rsplit('}', 1)[-1]


def validate_quran_xml(raw: bytes) -> dict:
    root = ET.fromstring(raw)
    surahs = [node for node in root.iter() if local_name(node.tag).lower() in {'sura', 'surah'}]
    if len(surahs) != 114:
        raise RuntimeError(f'Expected 114 surahs; found {len(surahs)}.')
    verse_rows = []
    canonical_lines = []
    counts = []
    for expected_surah, surah in enumerate(surahs, start=1):
        surah_number = int(surah.attrib.get('index') or surah.attrib.get('number') or expected_surah)
        if surah_number != expected_surah:
            raise RuntimeError(f'Surah order mismatch: expected {expected_surah}, got {surah_number}.')
        ayahs = [node for node in surah if local_name(node.tag).lower() in {'aya', 'ayah'}]
        if not ayahs:
            ayahs = [node for node in surah.iter() if local_name(node.tag).lower() in {'aya', 'ayah'}]
        counts.append(len(ayahs))
        for expected_ayah, ayah in enumerate(ayahs, start=1):
            number = int(ayah.attrib.get('index') or ayah.attrib.get('number') or expected_ayah)
            if number != expected_ayah:
                raise RuntimeError(f'Ayah order mismatch in {surah_number}: expected {expected_ayah}, got {number}.')
            text = ayah.attrib.get('text')
            if not text:
                raise RuntimeError(f'Empty ayah text at {surah_number}:{number}.')
            verse_rows.append((surah_number, number))
            global_id = len(verse_rows)
            canonical_lines.append(f'{global_id}\t{surah_number}:{number}\t{text}')
    if len(verse_rows) != 6236:
        raise RuntimeError(f'Expected 6236 ayahs; found {len(verse_rows)}.')
    expected_counts = [7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6]
    if counts != expected_counts:
        raise RuntimeError('Per-surah ayah counts do not match the standard Kufi/Hafs count table.')
    canonical = '\n'.join(canonical_lines).encode('utf-8')
    return {
        'surahs': len(surahs),
        'ayahs': len(verse_rows),
        'per_surah_counts': counts,
        'canonical_ayah_sha256': hashlib.sha256(canonical).hexdigest(),
    }


def validate_metadata_xml(raw: bytes) -> dict:
    root = ET.fromstring(raw)
    pages = [node for node in root.iter() if local_name(node.tag).lower() == 'page']
    juzs = [node for node in root.iter() if local_name(node.tag).lower() == 'juz']
    if len(pages) != 604:
        raise RuntimeError(f'Expected 604 Madani Mushaf page boundaries; found {len(pages)}.')
    if len(juzs) != 30:
        raise RuntimeError(f'Expected 30 juz boundaries; found {len(juzs)}.')
    for tag, nodes in (('page', pages), ('juz', juzs)):
        indexes = []
        for node in nodes:
            index = int(node.attrib.get('index', '0'))
            surah = int(node.attrib.get('sura', '0'))
            ayah = int(node.attrib.get('aya', '0'))
            if index < 1 or surah < 1 or surah > 114 or ayah < 1:
                raise RuntimeError(f'Invalid {tag} boundary metadata.')
            indexes.append(index)
        if indexes != list(range(1, len(nodes) + 1)):
            raise RuntimeError(f'{tag} boundary indexes are not contiguous.')
    return {'pages': len(pages), 'juz': len(juzs)}


def main() -> int:
    DATA.mkdir(parents=True, exist_ok=True)
    text_path = DATA / 'tanzil_uthmani_v1_1.xml'
    metadata_path = DATA / 'tanzil_quran_metadata.xml'
    raw = fetch(TEXT_DOWNLOAD_URL, text_path, {
        'quranType': 'uthmani', 'outType': 'xml', 'marks': 'true',
        'sajdah': 'true', 'rub': 'true', 'tatweel': 'true', 'agree': 'true',
    })
    metadata = fetch(METADATA_URL, metadata_path)
    counts = validate_quran_xml(raw)
    metadata_counts = validate_metadata_xml(metadata)
    (DATA / 'TANZIL_NOTICE.txt').write_text(NOTICE, encoding='utf-8')
    manifest = {
        'source': 'Tanzil Project',
        'edition': 'Uthmani, Version 1.1',
        'source_url': TEXT_SOURCE_URL,
        'metadata_url': METADATA_URL,
        'license': 'Creative Commons Attribution 3.0; verbatim copying only; text modification prohibited',
        'raw_xml_sha256': hashlib.sha256(raw).hexdigest(),
        'canonical_ayah_sha256': counts['canonical_ayah_sha256'],
        'metadata_sha256': hashlib.sha256(metadata).hexdigest(),
        'raw_bytes': len(raw),
        'counts': counts,
        'metadata_counts': metadata_counts,
        'review_required_before_app_activation': True,
        'editor_reviewed': False,
        'reviewer': None,
        'retrieved_utc': __import__('datetime').datetime.now(__import__('datetime').timezone.utc).isoformat(),
        'note': 'Raw XML is retained byte-for-byte. Do not edit Quran text. The sidecar manifest is not a scholar approval.',
    }
    (DATA / 'tanzil_manifest.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding='utf-8')
    print(json.dumps({k: manifest[k] for k in ('raw_xml_sha256', 'canonical_ayah_sha256', 'raw_bytes', 'counts', 'metadata_counts')}, ensure_ascii=False, indent=2))
    print('Downloaded and structurally validated. Editorial review is still required before app activation.')
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except Exception as exc:
        print(f'ERROR: {exc}', file=sys.stderr)
        raise SystemExit(1)
