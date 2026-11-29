from typing import Literal, NamedTuple

from kumo.data.candle import Candle


class Gap(NamedTuple):
    index: int  # middle candle; the gap is known once the next bar closes
    direction: Literal["up", "down"]
    low: float
    high: float
    unfilled_low: float  # what later wicks left of the zone; equal edges mean fully wicked
    unfilled_high: float
    dead_at: int | None  # first bar that closed through the far edge


def find_gaps(candles: list[Candle], min_size: float = 0.0) -> list[Gap]:
    """Three-candle fair value gaps with fill state.

    Up: the third low is above the first high. Down: the third high is below the
    first low. The gap must be strictly larger than 0 and at least `min_size`
    (price units), so touching wicks are not gaps. Later bars shrink the zone to
    its unfilled part, and a close through the far edge kills it.
    """
    gaps = []
    for index in range(1, len(candles) - 1):
        first, third = candles[index - 1], candles[index + 1]
        if third.low - first.high > 0 and third.low - first.high >= min_size:
            gap = Gap(index, "up", first.high, third.low, first.high, third.low, None)
        elif first.low - third.high > 0 and first.low - third.high >= min_size:
            gap = Gap(index, "down", third.high, first.low, third.high, first.low, None)
        else:
            continue
        gaps.append(_fill(gap, candles))
    return gaps


def _fill(gap: Gap, candles: list[Candle]) -> Gap:
    low, high = gap.low, gap.high
    for index in range(gap.index + 2, len(candles)):
        candle = candles[index]
        if gap.direction == "up":
            high = max(low, min(high, candle.low))
            dead = candle.close < gap.low
        else:
            low = min(high, max(low, candle.high))
            dead = candle.close > gap.high
        if dead:
            return gap._replace(unfilled_low=low, unfilled_high=high, dead_at=index)
    return gap._replace(unfilled_low=low, unfilled_high=high)
