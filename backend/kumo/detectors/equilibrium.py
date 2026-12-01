from typing import Literal, NamedTuple

from kumo.data.candle import Candle
from kumo.detectors.order_blocks import OrderBlock, find_order_blocks
from kumo.detectors.swings import SwingRule


class Equilibrium(NamedTuple):
    index: int  # bar this measurement starts at; it holds until the next record
    direction: Literal["up", "down"]  # direction of the break that set the range
    low: float
    high: float

    @property
    def price(self) -> float:
        return (self.low + self.high) / 2


def find_equilibria(
    candles: list[Candle],
    tolerance: float,
    rule: SwingRule = "two_candle",
    strength: int = 2,
    lookback: int = 10,
    blocks: list[OrderBlock] | None = None,
) -> list[Equilibrium]:
    """50% of the range from the swept extreme to the furthest price since.

    One range per order block: after a break up, from the lowest low since the sweep to
    the highest high, so below the midpoint is discount. A new extreme re-measures it.
    A range ends where the next order block's break begins. Shares its sweep and break
    rules (`tolerance`, `rule`, `strength`, `lookback`) with `find_order_blocks`.
    """
    if blocks is None:  # callers that have them already pass them
        blocks = find_order_blocks(candles, tolerance, rule, strength, lookback)
    found = []
    for position, block in enumerate(blocks):
        up = block.direction == "up"
        end = blocks[position + 1].break_index if position + 1 < len(blocks) else len(candles)
        span = candles[block.sweep_index : block.break_index + 1]
        low, high = min(c.low for c in span), max(c.high for c in span)
        found.append(Equilibrium(block.break_index, block.direction, low, high))
        for index in range(block.break_index + 1, end):
            if up and candles[index].high > high:
                high = candles[index].high
            elif not up and candles[index].low < low:
                low = candles[index].low
            else:
                continue
            found.append(Equilibrium(index, block.direction, low, high))
    return found
