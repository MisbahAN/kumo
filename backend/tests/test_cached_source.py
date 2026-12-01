from datetime import UTC, datetime, timedelta
from pathlib import Path

from kumo.data.cache import CandleCache
from kumo.data.cached_source import FIRST_FETCH, CachedSource
from kumo.data.candle import Candle, Timeframe

DAY = datetime(2024, 1, 1, tzinfo=UTC)
NOW = DAY + timedelta(days=10, hours=12)


class FakeSource:
    """One daily bar per day; records each requested range."""

    def __init__(self) -> None:
        self.calls: list[tuple[datetime, datetime]] = []

    def fetch(
        self, symbol: str, timeframe: Timeframe, start: datetime, end: datetime
    ) -> list[Candle]:
        self.calls.append((start, end))
        days = (end - start).days + 1
        bars = [Candle(start + timedelta(days=i), 1, 2, 0.5, 1.5, 10) for i in range(days)]
        return [bar for bar in bars if bar.ts < end and bar.ts <= NOW]


def make(tmp_path: Path) -> tuple[CachedSource, FakeSource]:
    source = FakeSource()
    return CachedSource(source, CandleCache(str(tmp_path / "c.sqlite")), lambda: NOW), source


def days(count: int) -> datetime:
    return DAY + timedelta(days=count)


def test_repeat_request_hits_cache(tmp_path: Path) -> None:
    cached, source = make(tmp_path)
    first = cached.fetch("NVDA", Timeframe.D1, days(0), days(5))
    again = cached.fetch("NVDA", Timeframe.D1, days(1), days(4))
    assert len(first) == 5 and len(again) == 3
    assert source.calls == [(days(0), days(5))]


def test_extends_only_missing_head_and_tail(tmp_path: Path) -> None:
    cached, source = make(tmp_path)
    cached.fetch("NVDA", Timeframe.D1, days(3), days(5))
    got = cached.fetch("NVDA", Timeframe.D1, days(1), days(8))
    assert source.calls[1:] == [(days(1), days(3)), (days(5), days(8))]
    assert len(got) == 7


def test_request_past_a_gap_fills_the_gap(tmp_path: Path) -> None:
    cached, source = make(tmp_path)
    cached.fetch("NVDA", Timeframe.D1, days(0), days(2))
    cached.fetch("NVDA", Timeframe.D1, days(6), days(8))
    assert source.calls[1] == (days(2), days(8))


def test_forming_bar_is_refetched_by_top_up(tmp_path: Path) -> None:
    cached, source = make(tmp_path)
    cached.fetch("NVDA", Timeframe.D1, days(8), days(20))  # runs past NOW
    cached.top_up("NVDA", Timeframe.D1)
    assert source.calls[1][0] == days(10)  # last bar opened before NOW is asked for again


def test_top_up_saves_a_timeframe_never_opened(tmp_path: Path) -> None:
    cached, source = make(tmp_path)
    cached.top_up("NVDA", Timeframe.M5)
    ((start, end),) = source.calls
    assert end - start == FIRST_FETCH[Timeframe.M5]
