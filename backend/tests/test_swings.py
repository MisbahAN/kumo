from kumo.detectors.swings import Swing, find_swings
from tests.candles import candles


def test_finds_swing_high_and_low() -> None:
    bars = candles((10, 8), (11, 9), (14, 10), (12, 9), (11, 7), (12, 8), (13, 9))
    assert find_swings(bars) == [Swing(2, "high", 14), Swing(4, "low", 7)]


def test_equal_highs_are_not_swings() -> None:
    bars = candles((10, 8), (11, 9), (14, 10), (14, 9), (11, 9), (10, 8))
    assert [s for s in find_swings(bars) if s.kind == "high"] == []


def test_edges_cannot_be_swings() -> None:
    assert find_swings(candles((20, 8), (11, 9), (10, 9))) == []


def test_larger_strength_rejects_a_smaller_swing() -> None:
    bars = candles((10, 8), (11, 8), (12, 8), (14, 8), (12, 8), (13, 8), (15, 8))
    assert Swing(3, "high", 14) in find_swings(bars, strength=2)
    assert Swing(3, "high", 14) not in find_swings(bars, strength=3)
