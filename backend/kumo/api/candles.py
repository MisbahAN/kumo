from datetime import UTC, datetime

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


def load_candles(
    source: CachedSource, symbol: str, timeframe: Timeframe, start: int, end: int
) -> list[Candle]:
    if start >= end:
        raise HTTPException(status_code=422, detail="start must be before end")
    first, last = datetime.fromtimestamp(start, UTC), datetime.fromtimestamp(end, UTC)
    if timeframe is Timeframe.H4:  # Yahoo has no 4h
        return resample_4h(source.fetch(symbol, Timeframe.H1, first, last))
    return source.fetch(symbol, timeframe, first, last)


@router.get("/candles")
async def get_candles(
    request: Request, symbol: str, timeframe: Timeframe, start: int, end: int
) -> list[CandleOut]:
    candles = load_candles(request.app.state.source, symbol, timeframe, start, end)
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
