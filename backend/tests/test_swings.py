from kumo.detectors.swings import Swing, find_swings
from tests.candles import candles

# (open, high, low, close)
UP = (10, 12, 9, 11)
UP_HIGHER = (11, 14, 10, 13)
DOWN = (13, 13.5, 11, 12)
DOWN_LOW = (12, 12.5, 10, 10.5)
UP_AGAIN = (10.5, 12, 10.2, 11.5)


def test_two_candle_high_and_low() -> None:
    bars = candles(UP, UP_HIGHER, DOWN, DOWN_LOW, UP_AGAIN)
    assert find_swings(bars) == [Swing(1, "high", 14, 2), Swing(3, "low", 10, 4)]


def test_two_candle_price_is_the_more_extreme_of_the_pair() -> None:
    bars = candles(UP, (11, 13, 10, 12.5), (12.5, 15, 11, 12))  # second candle's high is higher
    assert find_swings(bars) == [Swing(2, "high", 15, 2)]


def test_doji_makes_no_swing() -> None:
    bars = candles(UP, UP_HIGHER, (13, 13.5, 11, 13), DOWN_LOW, UP_AGAIN)
    assert find_swings(bars) == [Swing(3, "low", 10, 4)]


def test_two_same_colour_candles_make_no_swing() -> None:
    assert find_swings(candles(UP, UP_HIGHER, (13, 15, 12, 14))) == []


def test_fractal_finds_swing_high_and_low() -> None:
    bars = candles((10, 8), (11, 9), (14, 10), (12, 9), (11, 7), (12, 8), (13, 9))
    assert find_swings(bars, "fractal") == [Swing(2, "high", 14, 4), Swing(4, "low", 7, 6)]


def test_fractal_equal_highs_are_not_swings() -> None:
    bars = candles((10, 8), (11, 9), (14, 10), (14, 9), (11, 9), (10, 8))
    assert [s for s in find_swings(bars, "fractal") if s.kind == "high"] == []


def test_fractal_edges_cannot_be_swings() -> None:
    assert find_swings(candles((20, 8), (11, 9), (10, 9)), "fractal") == []


def test_fractal_larger_strength_rejects_a_smaller_swing() -> None:
    bars = candles((10, 8), (11, 8), (12, 8), (14, 8), (12, 8), (13, 8), (15, 8))
    assert Swing(3, "high", 14, 5) in find_swings(bars, "fractal", 2)
    assert find_swings(bars, "fractal", 3) == []
