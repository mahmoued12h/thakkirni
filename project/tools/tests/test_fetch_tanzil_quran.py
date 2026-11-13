import importlib.util
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / 'fetch_tanzil_quran.py'
SPEC = importlib.util.spec_from_file_location('fetch_tanzil_quran', SCRIPT)
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)

COUNTS = [7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6]


class TanzilValidatorTests(unittest.TestCase):
    def make_xml(self):
        pieces = ['<quran>']
        for surah, count in enumerate(COUNTS, start=1):
            pieces.append(f'<sura index="{surah}">')
            for ayah in range(1, count + 1):
                pieces.append(f'<aya index="{ayah}" text="نَصٌّ" />')
            pieces.append('</sura>')
        pieces.append('</quran>')
        return ''.join(pieces).encode('utf-8')

    def test_accepts_standard_114_surah_6236_ayah_structure(self):
        result = MODULE.validate_quran_xml(self.make_xml())
        self.assertEqual(result['surahs'], 114)
        self.assertEqual(result['ayahs'], 6236)
        self.assertEqual(result['per_surah_counts'], COUNTS)

    def test_rejects_wrong_surah_count(self):
        with self.assertRaises(RuntimeError):
            MODULE.validate_quran_xml(b'<quran><sura index="1"><aya index="1" text="x"/></sura></quran>')

    def test_accepts_mushaf_page_and_juz_boundaries(self):
        parts = ['<quran-data><pages>']
        for index in range(1, 605):
            parts.append(f'<page index="{index}" sura="1" aya="1"/>')
        parts.append('</pages><ajza>')
        for index in range(1, 31):
            parts.append(f'<juz index="{index}" sura="1" aya="1"/>')
        parts.append('</ajza></quran-data>')
        result = MODULE.validate_metadata_xml(''.join(parts).encode('utf-8'))
        self.assertEqual(result, {'pages': 604, 'juz': 30})


if __name__ == '__main__':
    unittest.main()
