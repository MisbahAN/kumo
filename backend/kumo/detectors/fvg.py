from typing import Literal, NamedTuple

from kumo.data.candle import Candle


class Gap(NamedTuple):
    index: int  # the candle before it is the first one; known once the last candle closes
    direction: Literal["up", "down"]
    low: float
    high: float
    unfilled_low: float  # what later wicks left of the zone; equal edges mean fully wicked
    unfilled_high: float
    dead_at: int | None  # first bar that closed through the far edge


def find_gaps(
    candles: list[Candle], min_size: float = 0.0, candle_count: Literal[2, 3] = 3
) -> list[Gap]:
    """Price gaps with fill state.

    Three candles (the usual fair value gap): the third low is above the first high, or
    the third high below the first low; `index` is the middle candle. Two candles: the
    same between neighbours, so nothing traded in between; `index` is the second.

    The gap must be strictly larger than 0 and at least `min_size` (price units), so
    touching wicks are not gaps. Later bars shrink the zone to its unfilled part, and a
    close through the far edge kills it.
    """
    gaps = []
    for index in range(1, len(candles) - (candle_count - 2)):
        last_index = index + candle_count - 2
        first, last = candles[index - 1], candles[last_index]
        if last.low - first.high > 0 and last.low - first.high >= min_size:
            gap = Gap(index, "up", first.high, last.low, first.high, last.low, None)
        elif first.low - last.high > 0 and first.low - last.high >= min_size:
            gap = Gap(index, "down", last.high, first.low, last.high, first.low, None)
        else:
            continue
        gaps.append(_fill(gap, candles, last_index + 1))
    return gaps


def first_full_fill(candles: list[Candle], gap: Gap, candle_count: Literal[2, 3]) -> int | None:
    """First later bar whose wick covers the whole gap, which uses it up."""
    for index in range(gap.index + candle_count - 1, len(candles)):
        bar = candles[index]
        if bar.low <= gap.low if gap.direction == "up" else bar.high >= gap.high:
            return index
    return None


def _fill(gap: Gap, candles: list[Candle], start: int) -> Gap:
    low, high = gap.low, gap.high
    for index in range(start, len(candles)):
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
