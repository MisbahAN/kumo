from collections.abc import Callable
from datetime import UTC, datetime

from kumo.data.cache import CandleCache
from kumo.data.candle import Candle, CandleSource, Timeframe


class CachedSource:
    """Serves candles from the cache and asks the source only for what is missing.

    Coverage per (symbol, timeframe) is one contiguous range, so a request that
    skips past it also fetches the gap in between.
    """

    def __init__(
        self,
        source: CandleSource,
        cache: CandleCache,
        now: Callable[[], datetime] = lambda: datetime.now(UTC),
    ) -> None:
        self._source = source
        self._cache = cache
        self._now = now

    def fetch(
        self, symbol: str, timeframe: Timeframe, start: datetime, end: datetime
    ) -> list[Candle]:
        cov_start, cov_end = self._cache.coverage(symbol, timeframe) or (start, start)
        if start < cov_start:
            cov_start = self._fill(symbol, timeframe, start, cov_start, cov_start, cov_end)[0]
        if end > cov_end:
            cov_end = self._fill(symbol, timeframe, cov_end, end, cov_start, cov_end)[1]
        self._cache.set_coverage(symbol, timeframe, cov_start, cov_end)
        return self._cache.get(symbol, timeframe, start, end)

    def covered_from(self, symbol: str, timeframe: Timeframe) -> datetime | None:
        """Oldest moment the cache has asked the source about."""
        covered = self._cache.coverage(symbol, timeframe)
        return covered[0] if covered else None

    def top_up(self, symbol: str, timeframe: Timeframe) -> None:
        """Fetch everything since the last covered bar. Run daily."""
        covered = self._cache.coverage(symbol, timeframe)
        if covered:
            self.fetch(symbol, timeframe, covered[0], self._now())

    def _fill(
        self,
        symbol: str,
        timeframe: Timeframe,
        start: datetime,
        end: datetime,
        cov_start: datetime,
        cov_end: datetime,
    ) -> tuple[datetime, datetime]:
        candles = self._source.fetch(symbol, timeframe, start, end)
        self._cache.put(symbol, timeframe, candles)
        # Newest bar is still forming: coverage stops at its open so the next fetch redoes it.
        filled_end = end if end <= self._now() else (candles[-1].ts if candles else start)
        return min(cov_start, start), max(cov_end, filled_end)
