import sys
from datetime import date
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from clima_pipeline.extract import chunk_windows, clamp_window  # noqa: E402


def test_chunk_windows_no_se_solapan_y_cubren_todo():
    ws = chunk_windows(date(2024, 1, 1), date(2024, 4, 9), 30)
    assert ws[0][0] == date(2024, 1, 1)
    assert ws[-1][1] == date(2024, 4, 9)
    for (_, e1), (s2, _) in zip(ws, ws[1:]):
        assert (s2 - e1).days == 1


def test_chunk_un_solo_dia():
    assert chunk_windows(date(2024, 5, 1), date(2024, 5, 1), 90) == [(date(2024, 5, 1), date(2024, 5, 1))]


def test_air_quality_se_recorta_antes_de_su_fecha_minima():
    start, end = clamp_window("air_quality", date(2020, 1, 1), date(2023, 1, 1))
    assert start >= date(2022, 1, 1)
    assert clamp_window("air_quality", date(2019, 1, 1), date(2020, 1, 1)) is None


def test_archive_no_se_recorta():
    assert clamp_window("archive", date(2020, 1, 1), date(2020, 2, 1)) == (date(2020, 1, 1), date(2020, 2, 1))
