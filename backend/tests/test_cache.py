from datetime import UTC, datetime, timedelta
from pathlib import Path

from kumo.data.cache import CandleCache
from kumo.data.candle import Candle, Timeframe

START = datetime(2024, 1, 2, 14, tzinfo=UTC)


def bars(count: int, close: float = 1.0) -> list[Candle]:
    return [Candle(START + timedelta(hours=i), 1, 2, 0.5, close, 10) for i in range(count)]


def test_round_trip_is_half_open_and_ordered(tmp_path: Path) -> None:
    cache = CandleCache(str(tmp_path / "c.sqlite"))
    cache.put("NVDA", Timeframe.H1, bars(5))
    got = cache.get("NVDA", Timeframe.H1, START + timedelta(hours=1), START + timedelta(hours=4))
    assert got == bars(5)[1:4]


def test_put_replaces_same_timestamp(tmp_path: Path) -> None:
    cache = CandleCache(str(tmp_path / "c.sqlite"))
    cache.put("NVDA", Timeframe.H1, bars(2, close=1.0))
    cache.put("NVDA", Timeframe.H1, bars(2, close=9.0))
    got = cache.get("NVDA", Timeframe.H1, START, START + timedelta(days=1))
    assert [c.close for c in got] == [9.0, 9.0]


def test_symbols_and_timeframes_are_separate(tmp_path: Path) -> None:
    cache = CandleCache(str(tmp_path / "c.sqlite"))
    cache.put("NVDA", Timeframe.H1, bars(2))
    end = START + timedelta(days=1)
    assert cache.get("MU", Timeframe.H1, START, end) == []
    assert cache.get("NVDA", Timeframe.M5, START, end) == []


def test_data_survives_reopen(tmp_path: Path) -> None:
    path = str(tmp_path / "c.sqlite")
    first = CandleCache(path)
    first.put("NVDA", Timeframe.D1, bars(1))
    first.close()
    got = CandleCache(path).get("NVDA", Timeframe.D1, START, START + timedelta(days=1))
    assert got == bars(1)
