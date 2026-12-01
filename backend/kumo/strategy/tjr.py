"""TJR's rules with the defaults in docs/STRATEGY_TJR.md (sections 2 to 7)."""

from collections.abc import Container
from datetime import date, datetime, time, timedelta
from typing import Literal, NamedTuple

from kumo.data.candle import Candle
from kumo.data.resample import NEW_YORK
from kumo.detectors.fvg import find_gaps
from kumo.detectors.order_blocks import OrderBlock, find_order_blocks
from kumo.detectors.sessions import SESSIONS
from kumo.detectors.structure import find_breaks
from kumo.detectors.swings import Swing, find_swings

SETUP_BAR = timedelta(minutes=15)
ENTRY_BAR = timedelta(minutes=5)
WINDOW = (time(9, 30), time(11))  # signal candles must close inside this, New York
STOP_BUFFER_TICKS = 2
MIN_REWARD_TO_RISK = 1.0
EQUAL_TOLERANCE_PCT = 0.05
LIQUIDITY_SESSIONS = tuple(s for s in SESSIONS if s.name in ("asia", "london"))


class Setup(NamedTuple):
    direction: Literal["up", "down"]  # up is a long
    entry_ts: datetime
    entry: float
    stop: float
    target: float
    end_ts: datetime | None  # bar that reached the stop or target; None while open


class _Zone(NamedTuple):
    low: float
    high: float
    needs_reaction: bool  # a gap wants a candle closing our way; a block only a touch


def find_setups(
    daily: list[Candle],
    setup: list[Candle],
    entry: list[Candle],
    tick_size: float,
    skip_days: Container[date] = (),
) -> list[Setup]:
    """At most one trade per New York day, using nothing after the signal candle.

    All three lists are oldest first: daily bars for bias, 15m for the sweep and break,
    5m for the entry. No trade is taken on a New York date in `skip_days`.
    """
    if not setup or not entry:
        return []
    # From the first bar: the last one would size past levels with a later price.
    tolerance = setup[0].close * EQUAL_TOLERANCE_PCT / 100
    # Detectors only look backwards, so running them once matches running them bar by bar.
    blocks = {
        block.break_index: block
        for block in find_order_blocks(setup, tolerance, sessions=LIQUIDITY_SESSIONS)
    }
    breaks = find_breaks(setup)
    flips = [b for i, b in enumerate(breaks) if i == 0 or b.kind == "choch"]
    gaps = find_gaps(setup)
    swings = find_swings(setup)
    daily_breaks = find_breaks(daily)

    found: dict[object, Setup] = {}
    for flip in flips:
        known_at = setup[flip.index].ts + SETUP_BAR
        day = known_at.astimezone(NEW_YORK).date()
        block = blocks.get(flip.index)
        bias = next(
            (
                b.direction
                for b in reversed(daily_breaks)
                if daily[b.index].ts.astimezone(NEW_YORK).date() < day
            ),
            None,
        )
        taken = day in found or day in skip_days
        if taken or block is None or flip.direction != bias or not _in_window(known_at):
            continue
        zones = [_Zone(block.low, block.high, False)] + [
            _Zone(g.low, g.high, True)
            for g in gaps
            if g.direction == bias and block.sweep_index <= g.index < flip.index
        ]
        trade = _enter(setup, entry, block, flip.index, zones, swings, tick_size)
        if trade:
            found[day] = trade
    return list(found.values())


def _in_window(closed_at: datetime) -> bool:
    return WINDOW[0] <= closed_at.astimezone(NEW_YORK).time() < WINDOW[1]


def _enter(
    setup: list[Candle],
    entry: list[Candle],
    block: OrderBlock,
    break_index: int,
    zones: list[_Zone],
    swings: list[Swing],
    tick_size: float,
) -> Setup | None:
    """Waits for price to come back to a zone in discount (long) or premium (short)."""
    up = block.direction == "up"
    swept = setup[block.sweep_index]
    sweep_extreme = swept.low if up else swept.high
    stop = sweep_extreme + (-1 if up else 1) * STOP_BUFFER_TICKS * tick_size
    move = setup[block.sweep_index : break_index + 1]
    furthest = max(c.high for c in move) if up else min(c.low for c in move)
    known_at = setup[break_index].ts + SETUP_BAR

    for i, bar in enumerate(entry[:-1]):
        if bar.ts < known_at:
            continue
        closed_at = bar.ts + ENTRY_BAR
        if closed_at.astimezone(NEW_YORK).date() != known_at.astimezone(NEW_YORK).date():
            return None
        if not _in_window(closed_at) or (bar.close < stop if up else bar.close > stop):
            return None
        middle = (sweep_extreme + furthest) / 2
        if any(_signals(bar, zone, up, middle) for zone in zones):
            fill = entry[i + 1]
            target = _target(setup, swings, up, fill.open, closed_at)
            risk = fill.open - stop if up else stop - fill.open
            if target is None or risk <= 0 or abs(target - fill.open) < MIN_REWARD_TO_RISK * risk:
                return None
            end_ts = _end(entry[i + 1 :], up, stop, target)
            return Setup(block.direction, fill.ts, fill.open, stop, target, end_ts)
        furthest = max(furthest, bar.high) if up else min(furthest, bar.low)
    return None


def _signals(bar: Candle, zone: _Zone, up: bool, middle: float) -> bool:
    if up:
        if zone.high > middle or bar.low > zone.high:
            return False
        return not zone.needs_reaction or (bar.close > bar.open and bar.close >= zone.low)
    if zone.low < middle or bar.high < zone.low:
        return False
    return not zone.needs_reaction or (bar.close < bar.open and bar.close <= zone.high)


def _target(
    setup: list[Candle], swings: list[Swing], up: bool, price: float, at: datetime
) -> float | None:
    """Nearest opposing swing beyond `price` that nothing has traded through yet."""
    closed = sum(1 for c in setup if c.ts + SETUP_BAR <= at)
    levels = []
    for swing in swings:
        if swing.known_at >= closed or swing.kind != ("high" if up else "low"):
            continue
        later = setup[swing.known_at + 1 : closed]
        if up and swing.price > price and all(c.high <= swing.price for c in later):
            levels.append(swing.price)
        elif not up and swing.price < price and all(c.low >= swing.price for c in later):
            levels.append(swing.price)
    if not levels:
        return None
    return min(levels) if up else max(levels)


def _end(bars: list[Candle], up: bool, stop: float, target: float) -> datetime | None:
    for bar in bars:
        stopped = bar.low <= stop if up else bar.high >= stop
        reached = bar.high >= target if up else bar.low <= target
        if stopped or reached:
            return bar.ts
    return None
