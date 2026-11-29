from datetime import datetime, timedelta
from itertools import groupby
from zoneinfo import ZoneInfo

from kumo.data.candle import Candle

NEW_YORK = ZoneInfo("America/New_York")
SESSION_OPEN_HOUR = 18  # CME futures reopen at 18:00 New York


def _bucket_start(ts: datetime) -> datetime:
    local = ts.astimezone(NEW_YORK)
    hours_in = ((local.hour - SESSION_OPEN_HOUR) % 24) % 4
    return (local - timedelta(hours=hours_in)).replace(minute=0, second=0, microsecond=0)


def resample_4h(hourly: list[Candle]) -> list[Candle]:
    """4h bars anchored to 18:00 New York: 18, 22, 02, 06, 10, 14.

    Matches how TradingView draws 4h futures bars. Stocks have no 18:00 session,
    so their first and last bars of a day are partial. Input must be sorted 1h bars.
    """
    result = []
    for start, group in groupby(hourly, key=lambda candle: _bucket_start(candle.ts)):
        bars = list(group)
        result.append(
            Candle(
                start.astimezone(bars[0].ts.tzinfo),
                bars[0].open,
                max(bar.high for bar in bars),
                min(bar.low for bar in bars),
                bars[-1].close,
                sum(bar.volume for bar in bars),
            )
        )
    return result
