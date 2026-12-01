from datetime import UTC, datetime, timedelta

from fastapi import APIRouter, Request
from pydantic import BaseModel

from kumo.api.candles import load_candles
from kumo.api.overlays import Direction
from kumo.data.candle import Timeframe
from kumo.strategy.tjr import find_setups

router = APIRouter()

DAILY_HISTORY = timedelta(days=2 * 365)
INTRADAY_HISTORY = timedelta(days=59)  # Yahoo keeps no more 5m and 15m bars


class SetupOut(BaseModel):
    direction: Direction  # up is a long
    entry_ts: int
    entry: float
    stop: float
    target: float
    end_ts: int | None  # when stop or target was reached


@router.get("/setups")
async def get_setups(request: Request, symbol: str, end: int) -> list[SetupOut]:
    """TJR trades over the last 59 days. Historical rules, not advice; news days not filtered."""
    until = datetime.fromtimestamp(end, UTC)

    def load(timeframe: Timeframe, history: timedelta):
        start = int((until - history).timestamp())
        return load_candles(request.app.state.source, symbol, timeframe, start, end)

    found = find_setups(
        load(Timeframe.D1, DAILY_HISTORY),
        load(Timeframe.M15, INTRADAY_HISTORY),
        load(Timeframe.M5, INTRADAY_HISTORY),
        # shortcut: right for ES, NQ and stocks; other futures need their own tick.
        tick_size=0.25 if symbol.endswith("=F") else 0.01,
    )
    return [
        SetupOut(
            direction=s.direction,
            entry_ts=int(s.entry_ts.timestamp()),
            entry=s.entry,
            stop=s.stop,
            target=s.target,
            end_ts=None if s.end_ts is None else int(s.end_ts.timestamp()),
        )
        for s in found
    ]
