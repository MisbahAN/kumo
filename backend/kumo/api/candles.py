from datetime import UTC, datetime, timedelta

from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel

from kumo.data.cached_source import CachedSource
from kumo.data.candle import Candle, Timeframe
from kumo.data.resample import resample_4h

router = APIRouter()


class CandleOut(BaseModel):
    ts: int  # unix seconds, bar open; what the chart library takes
    open: float
    high: float
    low: float
    close: float
    volume: float


# How much saved intraday history a chart takes on: more is slow to draw and detect on.
MOST_SAVED = {Timeframe.M1: timedelta(days=60), Timeframe.M5: timedelta(days=365)}


def load_candles(
    source: CachedSource,
    symbol: str,
    timeframe: Timeframe,
    start: int,
    end: int,
    include_saved: bool = False,
) -> list[Candle]:
    """`include_saved` reaches back past `start` to whatever the cache has kept."""
    if start >= end:
        raise HTTPException(status_code=422, detail="start must be before end")
    first, last = datetime.fromtimestamp(start, UTC), datetime.fromtimestamp(end, UTC)
    if include_saved:
        stored = Timeframe.H1 if timeframe is Timeframe.H4 else timeframe
        covered = source.covered_from(symbol, stored)
        if covered:
            oldest = last - MOST_SAVED.get(timeframe, last - covered)
            first = min(first, max(covered, oldest))
    if timeframe is Timeframe.H4:  # Yahoo has no 4h
        return resample_4h(source.fetch(symbol, Timeframe.H1, first, last))
    return source.fetch(symbol, timeframe, first, last)


@router.get("/candles")
async def get_candles(
    request: Request,
    symbol: str,
    timeframe: Timeframe,
    start: int,
    end: int,
    include_saved: bool = False,
) -> list[CandleOut]:
    candles = load_candles(request.app.state.source, symbol, timeframe, start, end, include_saved)
    return [
        CandleOut(
            ts=int(c.ts.timestamp()),
            open=c.open,
            high=c.high,
            low=c.low,
            close=c.close,
            volume=c.volume,
        )
        for c in candles
    ]
