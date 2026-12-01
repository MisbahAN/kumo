from kumo.detectors.structure import Break, find_breaks
from tests.candles import candles

# Swing high 14 at index 2 (known at 4), swing low 7 at index 4 (known at 6).
BASE = [(10, 8), (11, 9), (14, 10), (12, 9), (11, 7), (12, 8), (13, 9)]


def ohlc(close: float, high: float | None = None) -> tuple[float, float, float, float]:
    return (close, high or close, close - 1, close)


def test_first_break_is_bos() -> None:
    bars = candles(*BASE, ohlc(15))
    assert find_breaks(bars, rule="fractal") == [Break(7, "bos", "up", 14, 2)]


def test_wick_through_without_close_is_not_a_break() -> None:
    assert find_breaks(candles(*BASE, ohlc(13.5, high=16))) == []


def test_close_equal_to_level_is_not_a_break() -> None:
    assert find_breaks(candles(*BASE, ohlc(14))) == []


def test_break_against_trend_is_choch_then_with_trend_is_bos() -> None:
    bars = candles(*BASE, ohlc(15), ohlc(12), ohlc(6), ohlc(5))
    kinds = [(b.kind, b.direction) for b in find_breaks(bars, rule="fractal")]
    assert kinds == [("bos", "up"), ("choch", "down")]


def test_each_swing_breaks_once() -> None:
    bars = candles(*BASE, ohlc(15), ohlc(16), ohlc(17))
    assert len(find_breaks(bars, rule="fractal")) == 1


def test_swing_is_not_used_before_it_is_confirmed() -> None:
    # Index 4 closes above 14 before the high at index 2 is confirmed (bar 4).
    bars = candles((10, 8), (11, 9), (14, 10), (12, 9), ohlc(15))
    assert find_breaks(bars, rule="fractal") == []


def test_two_candle_swing_breaks_on_the_close() -> None:
    lead = [(10, 12, 9, 11), (11, 14, 10, 13), (13, 13.5, 11, 12)]  # swing high 14, known at 2
    assert find_breaks(candles(*lead, (12, 16, 12, 13.9))) == []
    assert find_breaks(candles(*lead, (12, 16, 12, 15))) == [Break(3, "bos", "up", 14, 1)]


def test_after_a_wick_above_the_high_the_close_must_pass_the_wick() -> None:
    # Swing high 14, then a wick to 16 that closes back, then a close between them.
    lead = [(10, 11, 9, 10.5), (10.5, 14, 10, 13), (13, 13.5, 11, 11.5), (11.5, 12, 10, 11)]
    swept = (11, 16, 10.5, 12)
    between = (12, 15.5, 11.5, 15)
    beyond = (15, 17, 14.5, 16.5)
    assert find_breaks(candles(*lead, swept, between)) == []
    (found,) = find_breaks(candles(*lead, swept, between, beyond))
    assert (found.index, found.level, found.swing_index) == (6, 16, 4)
