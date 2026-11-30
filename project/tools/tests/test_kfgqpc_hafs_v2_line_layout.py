"""Line-layout invariants of the bundled KFGQPC Hafs v2.0 CSV.

These checks guard the 15-line page reader: the reader trusts the recorded
line spans, so the data must hold these properties on every page.
"""
import csv
from pathlib import Path

CSV = (
    Path(__file__).resolve().parents[2]
    / "assets/data/kfgqpc_hafs_v2/hafsData_v2-0.csv"
)


def _rows():
    with CSV.open(encoding="utf-8-sig", newline="") as handle:
        return list(csv.DictReader(handle))


def test_line_spans_are_valid_and_words_cover_span():
    rows = _rows()
    assert len(rows) == 6236
    for row in rows:
        start = int(row["line_start"])
        end = int(row["line_end"])
        assert 1 <= start <= end <= 15
        words = [w for w in row["aya_text"].split(" ") if w.strip()]
        # The proportional splitter needs at least one word per spanned line.
        assert len(words) >= end - start + 1


def test_pages_are_complete_and_lines_stay_within_fifteen():
    rows = _rows()
    pages = {int(row["page"]) for row in rows}
    assert pages == set(range(1, 605))
    for row in rows:
        assert int(row["line_end"]) <= 15


def test_surah_header_and_basmalah_lines_are_free_in_data():
    rows = _rows()
    used = {}
    for row in rows:
        page = int(row["page"])
        used.setdefault(page, set()).update(
            range(int(row["line_start"]), int(row["line_end"]) + 1)
        )
    seen = set()
    for row in rows:
        surah = int(row["sura_no"])
        if surah in seen or int(row["aya_no"]) != 1:
            continue
        seen.add(surah)
        page = int(row["page"])
        line_start = int(row["line_start"])
        offset = 1 if surah in (1, 9) else 2
        header_line = line_start - offset
        assert header_line >= 1, f"surah {surah}: header would fall off page"
        for line in range(header_line, line_start):
            assert line not in used[page], (
                f"surah {surah} page {page}: ornament line {line} holds text"
            )
    assert seen == set(range(1, 115))
