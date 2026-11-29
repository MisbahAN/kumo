from itertools import pairwise
from typing import Literal, NamedTuple

from kumo.data.candle import Candle
from kumo.detectors.sessions import SESSIONS, Session, find_session_ranges
from kumo.detectors.swings import SwingRule, find_swings

Side = Literal["high", "low"]


class Sweep(NamedTuple):
    index: int
    side: Side  # which liquidity was taken
    level: float
    source: str  # a session name, or "equal" for equal highs/lows


class _Level(NamedTuple):
    known_at: int
    side: Side
    price: float
    source: str


def find_sweeps(
    candles: list[Candle],
    tolerance: float,
    rule: SwingRule = "two_candle",
    strength: int = 2,
    sessions: tuple[Session, ...] = SESSIONS,
    swing_levels: bool = True,
) -> list[Sweep]:
    """Wicks through a liquidity level that close back on the original side.

    Levels are every swing high/low (if `swing_levels`), finished session highs/lows
    and pairs of consecutive same-side swings within `tolerance` (price units). A
    level is judged once: the first bar to trade through it either sweeps it (closes
    back) or breaks it (closes beyond). One sweep per bar and price: an equal level
    wins over a session, and a session over a plain swing.
    """
    swings = find_swings(candles, rule, strength)
    levels = [_Level(s.known_at, s.kind, s.price, "swing") for s in swings if swing_levels]
    for found in find_session_ranges(candles, sessions):
        levels.append(_Level(found.last + 1, "high", found.high, found.name))
        levels.append(_Level(found.last + 1, "low", found.low, found.name))
    for side, pick in (("high", max), ("low", min)):
        same_side = [swing for swing in swings if swing.kind == side]
        for first, second in pairwise(same_side):
            if abs(first.price - second.price) <= tolerance:
                price = pick(first.price, second.price)
                levels.append(_Level(second.known_at, side, price, "equal"))

    sweeps = {}
    for level in levels:
        for index in range(level.known_at, len(candles)):
            candle = candles[index]
            if level.side == "high" and candle.high > level.price:
                if candle.close <= level.price:
                    sweeps[index, "high", level.price] = Sweep(
                        index, "high", level.price, level.source
                    )
                break
            if level.side == "low" and candle.low < level.price:
                if candle.close >= level.price:
                    sweeps[index, "low", level.price] = Sweep(
                        index, "low", level.price, level.source
                    )
                break
    return sorted(sweeps.values(), key=lambda sweep: sweep.index)
