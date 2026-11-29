from kumo.detectors.order_blocks import OrderBlock, find_order_blocks
from tests.candles import candles

# Swing high 14 (known at bar 4), swing low 7 (known at bar 6); bar 6 is a doji.
BASE = [(10, 8), (11, 9), (14, 10), (12, 9), (11, 7), (12, 8), (13, 9)]


def test_bullish_block_is_last_candle_before_the_run() -> None:
    bars = candles(*BASE, (11, 12, 10.5, 12), (12, 15.5, 12, 15))
    assert find_order_blocks(bars, rule="fractal") == [OrderBlock(6, "up", 9, 13, 8)]


def test_bearish_block_mirrors() -> None:
    bars = candles(*BASE, (9, 9.5, 7.5, 8), (8, 8, 5, 6))
    assert find_order_blocks(bars, rule="fractal") == [OrderBlock(6, "down", 9, 13, 8)]


def test_block_too_far_back_is_dropped() -> None:
    bars = candles(*BASE, (11, 12, 10.5, 12), (12, 15.5, 12, 15))
    assert find_order_blocks(bars, lookback=1, rule="fractal") == []
    assert len(find_order_blocks(bars, lookback=2, rule="fractal")) == 1


def test_break_on_an_opposite_coloured_bar_has_no_block() -> None:
    bars = candles(*BASE, (16, 16.5, 14.5, 15))  # gaps up through 14, closes red
    assert find_order_blocks(bars, rule="fractal") == []


def test_no_break_no_block() -> None:
    assert find_order_blocks(candles(*BASE, (11, 16, 10.5, 12))) == []
