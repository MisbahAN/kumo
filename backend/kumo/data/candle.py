from datetime import datetime
from enum import StrEnum
from typing import NamedTuple, Protocol


class Timeframe(StrEnum):
    M1 = "1m"
    M5 = "5m"
    M15 = "15m"
    H1 = "1h"
    H4 = "4h"
    D1 = "1D"
    W1 = "1W"
    MO1 = "1M"


class Candle(NamedTuple):
    ts: datetime  # bar open, timezone-aware UTC
    open: float
    high: float
    low: float
    close: float
    volume: float


class CandleSource(Protocol):
    def fetch(
        self, symbol: str, timeframe: Timeframe, start: datetime, end: datetime
    ) -> list[Candle]:
        """Candles with start <= ts < end, oldest first."""
        ...
