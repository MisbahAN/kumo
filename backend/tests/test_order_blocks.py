from kumo.detectors.order_blocks import OrderBlock, find_order_blocks, first_return
from tests.candles import candles

Row = tuple[float, float, float, float]  # open, high, low, close


def flat(high: float, low: float) -> Row:
    mid = (high + low) / 2
    return (mid, high, low, mid)


def mirror(rows: list[Row]) -> list[Row]:
    return [(100 - o, 100 - low, 100 - high, 100 - c) for o, high, low, c in rows]


# Swing high 14 (known at bar 4) and swing low 7 (known at bar 6); bar 6 is a doji.
BASE = [flat(*hl) for hl in [(10, 8), (11, 9), (14, 10), (12, 9), (11, 7), (12, 8), (13, 9)]]
# Two down candles; the second wicks under 7 and closes back above it (the sweep, bar 8).
LEG = [(10, 10.5, 8.5, 9), (9, 9.5, 6.5, 8)]
BREAK = (8, 15, 7.8, 14.5)  # closes above 14: bar 9


def blocks(rows: list[Row], **kwargs) -> list[OrderBlock]:
    return find_order_blocks(candles(*rows), tolerance=0, rule="fractal", **kwargs)


def test_leg_is_the_whole_run_into_the_sweep() -> None:
    assert blocks(BASE + LEG + [BREAK]) == [OrderBlock(7, "up", 6.5, 10.5, 9, 8)]


def test_wick_to_body_boxes_the_extreme_candle_only() -> None:
    found = blocks(BASE + LEG + [BREAK], zone="wick_to_body")
    assert found == [OrderBlock(8, "up", 6.5, 8, 9, 8)]


def test_bearish_mirror() -> None:
    assert blocks(mirror(BASE + LEG + [BREAK])) == [OrderBlock(7, "down", 89.5, 93.5, 9, 8)]


def test_leg_stops_at_a_candle_of_the_other_colour() -> None:
    rows = BASE + [(9.5, 10, 9, 9.8), (10, 10.5, 8.5, 9)] + [LEG[1], BREAK]
    assert blocks(rows)[0].index == 8  # the up candle at bar 7 ends the run


def test_sweep_must_be_within_lookback_of_the_break() -> None:
    assert blocks(BASE + LEG + [BREAK], lookback=0) == []
    assert len(blocks(BASE + LEG + [BREAK], lookback=1)) == 1


def test_break_without_a_sweep_has_no_block() -> None:
    assert blocks(BASE + [(11, 15, 10.5, 14.5)]) == []


def test_one_block_per_sweep() -> None:
    later = [(14.5, 16, 14, 15), (15, 15.5, 14, 14.5), (14.5, 15, 14, 14.2), (14.2, 17, 14, 17)]
    assert len(blocks(BASE + LEG + [BREAK] + later)) == 1


def test_a_block_is_used_once_price_returns_to_it() -> None:
    block = OrderBlock(0, "up", 8, 10, 1, 0)
    bars = candles((10, 8), (14, 11), (15, 11), (13, 9.5))
    assert first_return(bars, block) == 3
    assert first_return(bars[:3], block) is None
