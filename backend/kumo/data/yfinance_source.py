import time
from collections.abc import Callable
from datetime import datetime, timedelta

import pandas as pd
import yfinance as yf

from kumo.data.candle import Candle, Timeframe

type History = Callable[[str, str, datetime, datetime], pd.DataFrame]

INTERVALS = {
    Timeframe.M1: "1m",
    Timeframe.M5: "5m",
    Timeframe.M15: "15m",
    Timeframe.H1: "1h",
    Timeframe.D1: "1d",
    Timeframe.W1: "1wk",
    Timeframe.MO1: "1mo",
}
# Longest span Yahoo serves per request; daily and up have no limit.
MAX_SPAN = {
    Timeframe.M1: timedelta(days=7),
    Timeframe.M5: timedelta(days=59),
    Timeframe.M15: timedelta(days=59),
    Timeframe.H1: timedelta(days=729),
}
ATTEMPTS = 3


def _yahoo_history(symbol: str, interval: str, start: datetime, end: datetime) -> pd.DataFrame:
    return yf.Ticker(symbol).history(
        start=start, end=end, interval=interval, auto_adjust=False, prepost=True
    )


class YFinanceSource:
    def __init__(
        self, history: History = _yahoo_history, sleep: Callable[[float], None] = time.sleep
    ) -> None:
        self._history = history
        self._sleep = sleep

    def fetch(
        self, symbol: str, timeframe: Timeframe, start: datetime, end: datetime
    ) -> list[Candle]:
        """Candles with start <= ts < end, oldest first.

        shortcut: ranges older than Yahoo's intraday limit come back empty, not an error.
        """
        if timeframe is Timeframe.H4:
            raise ValueError("Yahoo has no 4h; fetch 1h and use resample_4h")
        span = MAX_SPAN.get(timeframe)
        candles: list[Candle] = []
        chunk_start = start
        while chunk_start < end:
            chunk_end = min(chunk_start + span, end) if span else end
            frame = self._with_retry(symbol, INTERVALS[timeframe], chunk_start, chunk_end)
            candles.extend(_to_candles(frame, start, end))
            chunk_start = chunk_end
        return candles

    def _with_retry(
        self, symbol: str, interval: str, start: datetime, end: datetime
    ) -> pd.DataFrame:
        for attempt in range(ATTEMPTS):
            try:
                return self._history(symbol, interval, start, end)
            except Exception:
                if attempt == ATTEMPTS - 1:
                    raise
                self._sleep(2**attempt)
        raise AssertionError("unreachable")


def _to_candles(frame: pd.DataFrame, start: datetime, end: datetime) -> list[Candle]:
    if frame.empty:
        return []
    candles = []
    for ts, row in frame.dropna(subset=["Open", "High", "Low", "Close"]).iterrows():
        bar_open = ts.tz_convert("UTC").to_pydatetime()
        if start <= bar_open < end:
            candles.append(
                Candle(bar_open, row["Open"], row["High"], row["Low"], row["Close"], row["Volume"])
            )
    return candles
