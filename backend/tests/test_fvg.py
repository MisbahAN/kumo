from kumo.detectors.fvg import Gap, find_gaps, first_full_fill
from tests.candles import candles


def test_bullish_gap() -> None:
    bars = candles((10, 8), (16, 10), (18, 12))
    assert find_gaps(bars) == [Gap(1, "up", 10, 12, 10, 12, None)]


def test_bearish_gap() -> None:
    bars = candles((18, 12), (12, 6), (10, 8))
    assert find_gaps(bars) == [Gap(1, "down", 10, 12, 10, 12, None)]


def test_touching_wicks_are_not_a_gap() -> None:
    assert find_gaps(candles((10, 8), (16, 10), (18, 10))) == []


def test_overlap_by_a_hair_is_not_a_gap() -> None:
    assert find_gaps(candles((10, 8), (16, 10), (18, 9.99))) == []


def test_min_size_filters_small_gaps() -> None:
    bars = candles((10, 8), (16, 10), (18, 10.5))
    assert find_gaps(bars, min_size=0.5) == [Gap(1, "up", 10, 10.5, 10, 10.5, None)]
    assert find_gaps(bars, min_size=0.6) == []


def test_needs_three_candles() -> None:
    assert find_gaps(candles((10, 8), (16, 12))) == []


# Up gap 10-12 known at bar 2; later bars are (open, high, low, close).
UP_GAP = [(10, 8), (16, 10), (18, 12)]


def fill_of(*later: tuple[float, ...]) -> tuple[float, float, int | None]:
    (gap,) = find_gaps(candles(*UP_GAP, *later))
    return gap.unfilled_low, gap.unfilled_high, gap.dead_at


def test_wick_into_the_gap_shrinks_it_from_the_near_edge() -> None:
    assert fill_of((13, 14, 11, 13)) == (10, 11, None)


def test_deeper_wicks_keep_the_deepest_fill() -> None:
    assert fill_of((13, 14, 10.5, 13), (13, 14, 11.5, 13)) == (10, 10.5, None)


def test_wick_through_the_far_edge_with_a_close_inside_is_alive() -> None:
    assert fill_of((12, 12.5, 9.5, 11)) == (10, 10, None)


def test_close_through_the_far_edge_kills_the_gap() -> None:
    assert fill_of((11, 11.5, 9, 9.5), (9, 13, 9, 12)) == (10, 10, 3)


def test_close_on_the_far_edge_is_not_through() -> None:
    assert fill_of((11, 11, 9, 10))[2] is None


def test_bearish_gap_fills_from_below() -> None:
    bars = candles((18, 12), (12, 6), (10, 8), (9, 11, 8.5, 9.5), (9.5, 13, 9, 12.5))
    (gap,) = find_gaps(bars)
    assert (gap.unfilled_low, gap.unfilled_high, gap.dead_at) == (12, 12, 4)


def test_two_candle_gap_is_between_neighbours() -> None:
    bars = candles((10, 8), (14, 11), (15, 12))
    found = find_gaps(bars, candle_count=2)
    assert [(g.index, g.low, g.high) for g in found] == [(1, 10, 11)]
    assert found[0].unfilled_high == 11  # the later bar never came back


def test_two_candle_gap_fills_from_the_next_bar() -> None:
    bars = candles((10, 8), (14, 11), (12, 10.5))
    assert find_gaps(bars, candle_count=2)[0].unfilled_high == 10.5


def test_full_fill_is_the_first_wick_across_the_whole_gap() -> None:
    bars = candles((10, 8), (14, 11), (15, 12), (13, 11), (12, 9))
    gap = find_gaps(bars)[0]
    assert first_full_fill(bars, gap, 3) == 4
    assert first_full_fill(bars[:4], gap, 3) is None
