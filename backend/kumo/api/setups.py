from datetime import UTC, datetime, timedelta
from typing import Annotated

from fastapi import APIRouter, Depends, Request
from pydantic import BaseModel

from kumo.api.candles import load_candles
from kumo.api.overlays import Direction
from kumo.api.rules import rules_query
from kumo.backtest.instruments import FUTURES, SHARE
from kumo.data.cached_source import CachedSource
from kumo.data.candle import Candle, Timeframe
from kumo.strategy.news_days import NEWS_DAYS
from kumo.strategy.tjr import EntryModel, Rules, find_setups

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


def load_history(
    source: CachedSource, symbol: str, until: datetime
) -> tuple[list[Candle], list[Candle], list[Candle]]:
    """Daily, 15m and 5m bars up to `until`. Older intraday bars the cache has kept are
    used too, so the tested range grows past Yahoo's 59 days."""

    def load(timeframe: Timeframe, history: timedelta) -> list[Candle]:
        start = until - history
        covered = source.covered_from(symbol, timeframe)
        if covered:
            start = min(start, covered)
        return load_candles(
            source, symbol, timeframe, int(start.timestamp()), int(until.timestamp())
        )

    return (
        load(Timeframe.D1, DAILY_HISTORY),
        load(Timeframe.M15, INTRADAY_HISTORY),
        load(Timeframe.M5, INTRADAY_HISTORY),
    )


@router.get("/setups")
async def get_setups(
    request: Request,
    symbol: str,
    end: int,
    rules: Annotated[Rules, Depends(rules_query)],
    skip_news: bool = True,
    entry_model: EntryModel = "ob_fvg_eq",
) -> list[SetupOut]:
    """TJR trades over the intraday history. Historical rules, not advice."""
    daily, setup, entry = load_history(
        request.app.state.source, symbol, datetime.fromtimestamp(end, UTC)
    )
    # shortcut: setups are only drawn, so an unlisted future gets a share's tick.
    tick = FUTURES.get(symbol, SHARE).tick
    skipped = NEWS_DAYS if skip_news else ()
    found = find_setups(daily, setup, entry, tick, skipped, entry_model, rules)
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
