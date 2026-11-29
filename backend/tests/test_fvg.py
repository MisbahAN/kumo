from kumo.detectors.fvg import Gap, find_gaps
from tests.candles import candles


def test_bullish_gap() -> None:
    bars = candles((10, 8), (16, 10), (18, 12))
    assert find_gaps(bars) == [Gap(1, "up", 10, 12)]


def test_bearish_gap() -> None:
    bars = candles((18, 12), (12, 6), (10, 8))
    assert find_gaps(bars) == [Gap(1, "down", 10, 12)]


def test_touching_wicks_are_not_a_gap() -> None:
    assert find_gaps(candles((10, 8), (16, 10), (18, 10))) == []


def test_overlap_by_a_hair_is_not_a_gap() -> None:
    assert find_gaps(candles((10, 8), (16, 10), (18, 9.99))) == []


def test_min_size_filters_small_gaps() -> None:
    bars = candles((10, 8), (16, 10), (18, 10.5))
    assert find_gaps(bars, min_size=0.5) == [Gap(1, "up", 10, 10.5)]
    assert find_gaps(bars, min_size=0.6) == []


def test_needs_three_candles() -> None:
    assert find_gaps(candles((10, 8), (16, 12))) == []
