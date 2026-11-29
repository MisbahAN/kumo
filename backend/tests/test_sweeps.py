from datetime import time

from kumo.detectors.sessions import Session
from kumo.detectors.sweeps import Sweep, find_sweeps
from tests.candles import candles

LONDON = (
    Session("london", time(2), time(5)),
)  # 07:00-10:00 UTC in January; bars start at 00:00 UTC
# London bars are indexes 7-9, range high 15 / low 8.
LEAD_IN = [(11, 9)] * 7 + [(12, 9), (15, 10), (13, 8)]


def test_session_high_wick_sweep() -> None:
    bars = candles(*LEAD_IN, (12, 16, 11, 14))
    assert find_sweeps(bars, tolerance=0, sessions=LONDON, rule="fractal") == [
        Sweep(10, "high", 15, "london")
    ]


def test_session_low_wick_sweep() -> None:
    bars = candles(*LEAD_IN, (12, 13, 7, 9))
    assert find_sweeps(bars, tolerance=0, sessions=LONDON, rule="fractal") == [
        Sweep(10, "low", 8, "london")
    ]


def test_close_beyond_the_level_is_a_break_not_a_sweep() -> None:
    bars = candles(*LEAD_IN, (14, 17, 13, 16.5))
    assert find_sweeps(bars, tolerance=0, sessions=LONDON, rule="fractal") == []


def test_touching_the_level_does_not_sweep() -> None:
    bars = candles(*LEAD_IN, (12, 15, 11, 14))
    assert find_sweeps(bars, tolerance=0, sessions=LONDON, rule="fractal") == []


def test_a_level_is_only_swept_once() -> None:
    bars = candles(*LEAD_IN, (12, 16, 11, 14), (12, 16.5, 11, 14))
    assert len(find_sweeps(bars, tolerance=0, sessions=LONDON, rule="fractal")) == 1


def test_no_sweep_inside_the_session_itself() -> None:
    assert find_sweeps(candles(*LEAD_IN), tolerance=0, sessions=LONDON) == []


EQUAL_HIGHS = [(10, 8), (11, 9), (14, 10), (12, 9), (11, 8), (12, 9), (14.2, 10), (12, 9), (11, 8)]


def test_equal_highs_sweep_uses_the_higher_one() -> None:
    bars = candles(*EQUAL_HIGHS, (12, 15, 11, 13))
    assert find_sweeps(bars, tolerance=0.5, sessions=(), rule="fractal") == [
        Sweep(9, "high", 14.2, "equal")
    ]


def test_highs_further_apart_than_tolerance_are_not_equal() -> None:
    bars = candles(*EQUAL_HIGHS, (12, 15, 11, 13))
    assert find_sweeps(bars, tolerance=0.1, sessions=(), rule="fractal") == []
