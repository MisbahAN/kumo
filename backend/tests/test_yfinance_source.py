from datetime import UTC, datetime, timedelta
from pathlib import Path

import pandas as pd
import pytest

from kumo.data.candle import Timeframe
from kumo.data.yfinance_source import YFinanceSource

FIXTURE = Path(__file__).parent / "fixtures" / "nvda_1h.csv"
START = datetime(2026, 11, 23, tzinfo=UTC)


def nvda_1h() -> pd.DataFrame:
    frame = pd.read_csv(FIXTURE, index_col=0)
    frame.index = pd.to_datetime(frame.index, utc=True).tz_convert("America/New_York")
    return frame


def test_converts_recorded_frame_to_utc_candles() -> None:
    frame = nvda_1h()
    source = YFinanceSource(lambda *_: frame)
    candles = source.fetch("NVDA", Timeframe.H1, START, START + timedelta(days=3))
    assert len(candles) == len(frame)
    assert candles[0].ts == frame.index[0].to_pydatetime()
    assert candles[0].ts.utcoffset() == timedelta(0)
    assert candles[0].open == frame["Open"].iloc[0]


def test_drops_rows_outside_range_and_nan_rows() -> None:
    frame = nvda_1h()
    frame.iloc[0, 0] = float("nan")
    source = YFinanceSource(lambda *_: frame)
    end = frame.index[5].to_pydatetime()
    candles = source.fetch("NVDA", Timeframe.H1, START, end)
    assert [c.ts for c in candles] == [t.to_pydatetime() for t in frame.index[1:5]]


def test_splits_one_minute_range_into_seven_day_chunks() -> None:
    calls = []

    def history(symbol: str, interval: str, start: datetime, end: datetime) -> pd.DataFrame:
        calls.append((interval, start, end))
        return pd.DataFrame()

    YFinanceSource(history).fetch("NVDA", Timeframe.M1, START, START + timedelta(days=20))
    assert [(end - start).days for _, start, end in calls] == [7, 7, 6]
    assert calls[1][1] == calls[0][2]
    assert {interval for interval, _, _ in calls} == {"1m"}


def test_retries_with_backoff_then_gives_up() -> None:
    sleeps: list[float] = []
    attempts = []

    def flaky(*_: object) -> pd.DataFrame:
        attempts.append(1)
        raise ConnectionError("rate limited")

    source = YFinanceSource(flaky, sleeps.append)
    with pytest.raises(ConnectionError):
        source.fetch("NVDA", Timeframe.D1, START, START + timedelta(days=1))
    assert len(attempts) == 3 and sleeps == [1, 2]


def test_rejects_4h() -> None:
    with pytest.raises(ValueError):
        YFinanceSource().fetch("NVDA", Timeframe.H4, START, START)
