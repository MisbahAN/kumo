from collections import defaultdict
from typing import Literal, NamedTuple

from kumo.data.candle import Candle
from kumo.detectors.swings import Swing, SwingRule, find_swings


class Break(NamedTuple):
    index: int  # bar that closed beyond the level
    kind: Literal["bos", "choch"]
    direction: Literal["up", "down"]
    level: float
    swing_index: int


def find_breaks(
    candles: list[Candle], rule: SwingRule = "two_candle", strength: int = 2
) -> list[Break]:
    """Close-through breaks of the latest confirmed swing.

    A break with the trend is a BOS; the first break against it is a CHoCH. The
    first break ever is a BOS. A wick through the level that closes back is a sweep,
    not a break, and its tip becomes the level to close past. Each swing breaks at
    most once.
    """
    confirmed_at: dict[int, list[Swing]] = defaultdict(list)
    for swing in find_swings(candles, rule, strength):
        confirmed_at[swing.known_at].append(swing)

    breaks = []
    trend = None
    high = low = None
    for index, candle in enumerate(candles):
        for swing in confirmed_at[index]:
            if swing.kind == "high":
                high = swing
            else:
                low = swing
        if high and candle.close > high.price:
            kind = "choch" if trend == "down" else "bos"
            breaks.append(Break(index, kind, "up", high.price, high.index))
            trend, high = "up", None
        elif low and candle.close < low.price:
            kind = "choch" if trend == "up" else "bos"
            breaks.append(Break(index, kind, "down", low.price, low.index))
            trend, low = "down", None
        # After the checks: a bar is judged against what stood before it.
        if high and candle.high > high.price:
            high = high._replace(index=index, price=candle.high)
        if low and candle.low < low.price:
            low = low._replace(index=index, price=candle.low)
    return breaks
