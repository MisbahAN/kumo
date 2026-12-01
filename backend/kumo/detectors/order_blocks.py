from bisect import bisect_right
from typing import Literal, NamedTuple

from kumo.data.candle import Candle
from kumo.detectors.sessions import SESSIONS, Session
from kumo.detectors.structure import find_breaks
from kumo.detectors.sweeps import find_sweeps
from kumo.detectors.swings import SwingRule


class OrderBlock(NamedTuple):
    index: int  # first candle of the zone
    direction: Literal["up", "down"]  # direction of the break it launched
    low: float
    high: float
    break_index: int
    sweep_index: int


def find_order_blocks(
    candles: list[Candle],
    tolerance: float,
    rule: SwingRule = "two_candle",
    strength: int = 2,
    lookback: int = 10,
    zone: Literal["leg", "wick_to_body"] = "leg",
    sessions: tuple[Session, ...] = SESSIONS,
) -> list[OrderBlock]:
    """TJR's order block: the leg that ran into the liquidity swept before a break.

    For a break up, take the latest sweep of a low at most `lookback` bars before it.
    The leg is the run of down candles ending on the sweep candle (or the one before
    it if the sweep candle is not down). `zone="leg"` boxes the whole run;
    `"wick_to_body"` boxes only the run's extreme candle, from its wick to where its
    body starts. A sweep gives one block, even if several breaks follow it.
    """
    sweeps = find_sweeps(candles, tolerance, rule, strength, sessions)
    # Oldest first, so the latest sweep before a break is found without scanning them all.
    side_to_indexes = {
        side: [s.index for s in sweeps if s.side == side] for side in ("high", "low")
    }
    blocks = []
    used = set()
    for found in find_breaks(candles, rule, strength):
        up = found.direction == "up"
        side = "low" if up else "high"
        indexes = side_to_indexes[side]
        position = bisect_right(indexes, found.index) - 1
        latest = indexes[position] if position >= 0 else None
        sweep_index = latest if latest is not None and found.index - latest <= lookback else None
        if sweep_index is None or sweep_index in used:
            continue
        end = sweep_index if _is_leg(candles[sweep_index], up) else sweep_index - 1
        start = end
        while start >= 0 and _is_leg(candles[start], up):
            start -= 1
        start += 1
        if start > end or end < 0:
            continue
        leg = range(start, end + 1)
        if zone == "leg":
            index = start
            low = min(candles[i].low for i in leg)
            high = max(candles[i].high for i in leg)
        elif up:
            index = min(leg, key=lambda i: candles[i].low)
            low = candles[index].low
            high = min(candles[index].open, candles[index].close)
        else:
            index = max(leg, key=lambda i: candles[i].high)
            low = max(candles[index].open, candles[index].close)
            high = candles[index].high
        used.add(sweep_index)
        blocks.append(OrderBlock(index, found.direction, low, high, found.index, sweep_index))
    return blocks


def first_return(candles: list[Candle], block: OrderBlock) -> int | None:
    """First bar after the break that trades back into the block, which uses it up."""
    for index in range(block.break_index + 1, len(candles)):
        up = block.direction == "up"
        if candles[index].low <= block.high if up else candles[index].high >= block.low:
            return index
    return None


def _is_leg(candle: Candle, up: bool) -> bool:
    """Down candle for a break up, up candle for a break down."""
    return candle.close < candle.open if up else candle.close > candle.open
