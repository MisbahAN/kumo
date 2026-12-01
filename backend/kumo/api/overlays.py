from typing import Literal

from fastapi import APIRouter, Query, Request
from pydantic import BaseModel

from kumo.api.candles import load_candles
from kumo.data.candle import Candle, Timeframe
from kumo.data.resample import NEW_YORK
from kumo.detectors.equilibrium import find_equilibria
from kumo.detectors.fvg import find_gaps, first_full_fill
from kumo.detectors.order_blocks import find_order_blocks, first_return
from kumo.detectors.sessions import find_session_ranges
from kumo.detectors.structure import find_breaks
from kumo.detectors.sweeps import find_sweeps
from kumo.detectors.swings import SwingRule, find_swings
from kumo.strategy.news_days import RELEASES

router = APIRouter()

Direction = Literal["up", "down"]
Side = Literal["high", "low"]


class GapOut(BaseModel):
    ts: int  # unix seconds of the bar each overlay is anchored to
    first_ts: int  # first of the three candles, where the gap is drawn from
    direction: Direction
    low: float
    high: float
    unfilled_low: float
    unfilled_high: float
    dead_ts: int | None
    used_ts: int | None  # when a wick first covered all of it


class OrderBlockOut(BaseModel):
    ts: int
    break_ts: int
    sweep_ts: int
    direction: Direction
    low: float
    high: float
    used_ts: int | None  # when price first came back into it


class SwingOut(BaseModel):
    ts: int
    kind: Side
    price: float


class BreakOut(BaseModel):
    ts: int
    swing_ts: int
    kind: Literal["bos", "choch"]
    direction: Direction
    level: float


class SweepOut(BaseModel):
    ts: int
    side: Side
    level: float
    source: str
    level_ts: int  # bar that made the swept level


class EquilibriumOut(BaseModel):
    ts: int  # holds until the next record
    direction: Direction
    low: float
    high: float
    price: float


class SessionOut(BaseModel):
    name: str
    start_ts: int
    end_ts: int
    high: float
    low: float


class TrendOut(BaseModel):
    direction: Direction | None  # None until the first break


@router.get("/trend")
async def get_trend(
    request: Request,
    symbol: str,
    timeframe: Timeframe,
    start: int,
    end: int,
    swing_rule: SwingRule = "two_candle",
) -> TrendOut:
    """Trend is the direction of the last break of structure (docs/STRATEGY_TJR.md 1.2)."""
    candles = load_candles(request.app.state.source, symbol, timeframe, start, end)
    breaks = find_breaks(candles, swing_rule)
    return TrendOut(direction=breaks[-1].direction if breaks else None)


class NewsOut(BaseModel):
    name: str
    start_ts: int
    end_ts: int


def _news(candles: list[Candle]) -> list[NewsOut]:
    """Releases on the days the candles cover."""
    if not candles:
        return []
    first, last = (c.ts.astimezone(NEW_YORK).date() for c in (candles[0], candles[-1]))
    return [
        NewsOut(name=r.name, start_ts=int(r.start.timestamp()), end_ts=int(r.end.timestamp()))
        for r in RELEASES
        if first <= r.start.date() <= last
    ]


class Overlays(BaseModel):
    gaps: list[GapOut]
    order_blocks: list[OrderBlockOut]
    swings: list[SwingOut]
    breaks: list[BreakOut]
    sweeps: list[SweepOut]
    equilibria: list[EquilibriumOut]
    sessions: list[SessionOut]
    news: list[NewsOut]


@router.get("/overlays")
async def get_overlays(
    request: Request,
    symbol: str,
    timeframe: Timeframe,
    start: int,
    end: int,
    equal_tolerance_pct: float = 0.05,
    swing_rule: SwingRule = "two_candle",
    gap_candles: int = Query(3, ge=2, le=3),
    include_saved: bool = False,
) -> Overlays:
    """All Smart Money overlays for the range; the app toggles them.

    `equal_tolerance_pct` is how close two highs or lows must be, in percent of the last close,
    to count as equal. `gap_candles` is 3 for fair value gaps, 2 for plain price gaps.
    `swing_rule` picks how swings are found: TJR's `two_candle` or `fractal`.
    """
    candles = load_candles(request.app.state.source, symbol, timeframe, start, end, include_saved)
    ts = [int(candle.ts.timestamp()) for candle in candles]
    tolerance = candles[-1].close * equal_tolerance_pct / 100 if candles else 0.0
    blocks = find_order_blocks(candles, tolerance, swing_rule)
    return Overlays(
        news=_news(candles),
        gaps=[
            GapOut(
                ts=ts[g.index],
                first_ts=ts[g.index - 1],
                direction=g.direction,
                low=g.low,
                high=g.high,
                unfilled_low=g.unfilled_low,
                unfilled_high=g.unfilled_high,
                dead_ts=None if g.dead_at is None else ts[g.dead_at],
                used_ts=None
                if (filled := first_full_fill(candles, g, gap_candles)) is None
                else ts[filled],
            )
            for g in find_gaps(candles, candle_count=gap_candles)
        ],
        order_blocks=[
            OrderBlockOut(
                ts=ts[b.index],
                break_ts=ts[b.break_index],
                sweep_ts=ts[b.sweep_index],
                direction=b.direction,
                low=b.low,
                high=b.high,
                used_ts=None if (used := first_return(candles, b)) is None else ts[used],
            )
            for b in blocks
        ],
        swings=[
            SwingOut(ts=ts[s.index], kind=s.kind, price=s.price)
            for s in find_swings(candles, swing_rule)
        ],
        breaks=[
            BreakOut(
                ts=ts[b.index],
                swing_ts=ts[b.swing_index],
                kind=b.kind,
                direction=b.direction,
                level=b.level,
            )
            for b in find_breaks(candles, swing_rule)
        ],
        sweeps=[
            SweepOut(
                ts=ts[s.index],
                side=s.side,
                level=s.level,
                source=s.source,
                level_ts=ts[s.origin],
            )
            for s in find_sweeps(candles, tolerance, swing_rule)
        ],
        equilibria=[
            EquilibriumOut(
                ts=ts[e.index], direction=e.direction, low=e.low, high=e.high, price=e.price
            )
            for e in find_equilibria(candles, tolerance, swing_rule, blocks=blocks)
        ],
        sessions=[
            SessionOut(name=r.name, start_ts=ts[r.first], end_ts=ts[r.last], high=r.high, low=r.low)
            for r in find_session_ranges(candles)
        ],
    )
