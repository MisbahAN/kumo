import sqlite3
from datetime import UTC, datetime

from kumo.data.candle import Candle, Timeframe


class CandleCache:
    def __init__(self, path: str) -> None:
        self._db = sqlite3.connect(path)
        self._db.execute(
            """CREATE TABLE IF NOT EXISTS candles (
                symbol TEXT NOT NULL, interval TEXT NOT NULL, ts INTEGER NOT NULL,
                open REAL NOT NULL, high REAL NOT NULL, low REAL NOT NULL,
                close REAL NOT NULL, volume REAL NOT NULL,
                PRIMARY KEY (symbol, interval, ts)
            ) WITHOUT ROWID"""
        )

    def put(self, symbol: str, timeframe: Timeframe, candles: list[Candle]) -> None:
        """Insert candles, replacing any already stored at the same timestamp."""
        rows = [(symbol, timeframe.value, int(c.ts.timestamp()), *c[1:]) for c in candles]
        with self._db:
            self._db.executemany("INSERT OR REPLACE INTO candles VALUES (?,?,?,?,?,?,?,?)", rows)

    def get(
        self, symbol: str, timeframe: Timeframe, start: datetime, end: datetime
    ) -> list[Candle]:
        """Stored candles with start <= ts < end, oldest first."""
        rows = self._db.execute(
            "SELECT ts, open, high, low, close, volume FROM candles"
            " WHERE symbol=? AND interval=? AND ts>=? AND ts<? ORDER BY ts",
            (symbol, timeframe.value, int(start.timestamp()), int(end.timestamp())),
        )
        return [Candle(datetime.fromtimestamp(ts, UTC), *rest) for ts, *rest in rows]

    def close(self) -> None:
        self._db.close()
