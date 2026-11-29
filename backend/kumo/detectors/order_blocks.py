from typing import Literal, NamedTuple

from kumo.data.candle import Candle
from kumo.detectors.structure import find_breaks
from kumo.detectors.swings import SwingRule


class OrderBlock(NamedTuple):
    index: int
    direction: Literal["up", "down"]  # direction of the break it launched
    low: float
    high: float
    break_index: int


def find_order_blocks(
    candles: list[Candle], rule: SwingRule = "two_candle", strength: int = 2, lookback: int = 10
) -> list[OrderBlock]:
    """The last opposing candle before the run of candles that broke structure.

    Walk back from the breaking bar over same-colour candles; the first candle
    of the other colour (a doji counts as opposing) is the block. No block if the
    breaking bar has the wrong colour or the block is more than `lookback` bars back.
    """
    blocks = []
    for found in find_breaks(candles, rule, strength):
        sign = 1 if found.direction == "up" else -1
        index = found.index
        while index >= 0 and (candles[index].close - candles[index].open) * sign > 0:
            index -= 1
        if index == found.index or index < 0 or found.index - index > lookback:
            continue
        block = candles[index]
        blocks.append(OrderBlock(index, found.direction, block.low, block.high, found.index))
    return blocks
