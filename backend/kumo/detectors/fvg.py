from typing import Literal, NamedTuple

from kumo.data.candle import Candle


class Gap(NamedTuple):
    index: int  # middle candle; the gap is known once the next bar closes
    direction: Literal["up", "down"]
    low: float
    high: float


def find_gaps(candles: list[Candle], min_size: float = 0.0) -> list[Gap]:
    """Three-candle fair value gaps.

    Up: the third low is above the first high. Down: the third high is below the
    first low. The gap must be strictly larger than 0 and at least `min_size`
    (price units), so touching wicks are not gaps.
    """
    gaps = []
    for index in range(1, len(candles) - 1):
        first, third = candles[index - 1], candles[index + 1]
        if third.low - first.high > 0 and third.low - first.high >= min_size:
            gaps.append(Gap(index, "up", first.high, third.low))
        elif first.low - third.high > 0 and first.low - third.high >= min_size:
            gaps.append(Gap(index, "down", third.high, first.low))
    return gaps
