from typing import Literal, NamedTuple

from kumo.data.candle import Candle

SwingRule = Literal["two_candle", "fractal"]


class Swing(NamedTuple):
    index: int  # candle that made the extreme
    kind: Literal["high", "low"]
    price: float
    known_at: int  # first bar that may use it; earlier use would look ahead


def find_swings(
    candles: list[Candle], rule: SwingRule = "two_candle", strength: int = 2
) -> list[Swing]:
    """Swing highs and lows, oldest known first.

    `two_candle` (TJR): a high is an up candle then a down candle, priced at the higher
    of the two highs; lows mirror it. Dojis make no swing. Known at the second close.

    `fractal`: a high above (or a low below) the `strength` bars on each side. Ties are
    not swings. Known `strength` bars later.
    """
    if rule == "fractal":
        return _fractal(candles, strength)
    swings = []
    for known_at in range(1, len(candles)):
        first, second = candles[known_at - 1], candles[known_at]
        if first.close > first.open and second.close < second.open:
            index = known_at - 1 if first.high >= second.high else known_at
            swings.append(Swing(index, "high", candles[index].high, known_at))
        elif first.close < first.open and second.close > second.open:
            index = known_at - 1 if first.low <= second.low else known_at
            swings.append(Swing(index, "low", candles[index].low, known_at))
    return swings


def _fractal(candles: list[Candle], strength: int) -> list[Swing]:
    swings = []
    for index in range(strength, len(candles) - strength):
        bar = candles[index]
        others = candles[index - strength : index] + candles[index + 1 : index + strength + 1]
        if all(bar.high > other.high for other in others):
            swings.append(Swing(index, "high", bar.high, index + strength))
        if all(bar.low < other.low for other in others):
            swings.append(Swing(index, "low", bar.low, index + strength))
    return swings
