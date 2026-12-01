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
    assert find_sweeps(bars, tolerance=0, sessions=LONDON, rule="fractal", swing_levels=False) == [
        Sweep(10, "high", 15, "london", 8)
    ]


def test_session_low_wick_sweep() -> None:
    bars = candles(*LEAD_IN, (12, 13, 7, 9))
    assert find_sweeps(bars, tolerance=0, sessions=LONDON, rule="fractal", swing_levels=False) == [
        Sweep(10, "low", 8, "london", 9)
    ]


def test_close_beyond_the_level_is_a_break_not_a_sweep() -> None:
    bars = candles(*LEAD_IN, (14, 17, 13, 16.5))
    assert find_sweeps(bars, tolerance=0, sessions=LONDON, rule="fractal", swing_levels=False) == []


def test_touching_the_level_does_not_sweep() -> None:
    bars = candles(*LEAD_IN, (12, 15, 11, 14))
    assert find_sweeps(bars, tolerance=0, sessions=LONDON, rule="fractal", swing_levels=False) == []


def test_a_level_is_only_swept_once() -> None:
    bars = candles(*LEAD_IN, (12, 16, 11, 14), (12, 16.5, 11, 14))
    assert (
        len(find_sweeps(bars, tolerance=0, sessions=LONDON, rule="fractal", swing_levels=False))
        == 1
    )


def test_no_sweep_inside_the_session_itself() -> None:
    assert find_sweeps(candles(*LEAD_IN), tolerance=0, sessions=LONDON) == []


EQUAL_HIGHS = [(10, 8), (11, 9), (14, 10), (12, 9), (11, 8), (12, 9), (14.2, 10), (12, 9), (11, 8)]


def test_equal_highs_sweep_uses_the_higher_one() -> None:
    bars = candles(*EQUAL_HIGHS, (12, 15, 11, 13))
    assert find_sweeps(bars, tolerance=0.5, sessions=(), rule="fractal", swing_levels=False) == [
        Sweep(9, "high", 14.2, "equal", 2)
    ]


def test_highs_further_apart_than_tolerance_are_not_equal() -> None:
    bars = candles(*EQUAL_HIGHS, (12, 15, 11, 13))
    assert find_sweeps(bars, tolerance=0.1, sessions=(), rule="fractal", swing_levels=False) == []


SWING_HIGH = [(10, 8), (11, 9), (14, 10), (12, 9), (11, 8), (12, 9), (13, 9)]  # high 14, known at 4


def swing_sweeps(*later: tuple[float, ...], **kwargs) -> list[Sweep]:
    return find_sweeps(
        candles(*SWING_HIGH, *later), tolerance=0, sessions=(), rule="fractal", **kwargs
    )


def test_swing_high_wick_sweep() -> None:
    assert swing_sweeps((12, 15, 11, 13)) == [Sweep(7, "high", 14, "swing", 2)]


def test_swing_levels_can_be_turned_off() -> None:
    assert swing_sweeps((12, 15, 11, 13), swing_levels=False) == []


def test_close_through_a_swing_is_a_break() -> None:
    assert swing_sweeps((14, 16, 13, 15.5)) == []


def test_equal_level_replaces_the_swing_at_the_same_price() -> None:
    bars = candles(*EQUAL_HIGHS, (12, 15, 11, 13))
    found = find_sweeps(bars, tolerance=0.5, sessions=(), rule="fractal")
    assert sorted((s.level, s.source) for s in found) == [(14, "swing"), (14.2, "equal")]
