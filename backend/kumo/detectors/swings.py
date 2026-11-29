from typing import Literal, NamedTuple

from kumo.data.candle import Candle


class Swing(NamedTuple):
    index: int
    kind: Literal["high", "low"]
    price: float


def find_swings(candles: list[Candle], strength: int = 2) -> list[Swing]:
    """Fractal swings: a high above (or a low below) the `strength` bars on each side.

    Ties are not swings, so equal highs produce none. A swing is only known
    `strength` bars after its index; callers must not use it earlier.
    """
    swings = []
    for index in range(strength, len(candles) - strength):
        bar = candles[index]
        others = candles[index - strength : index] + candles[index + 1 : index + strength + 1]
        if all(bar.high > other.high for other in others):
            swings.append(Swing(index, "high", bar.high))
        if all(bar.low < other.low for other in others):
            swings.append(Swing(index, "low", bar.low))
    return swings
