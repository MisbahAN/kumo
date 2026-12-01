from datetime import UTC, datetime, timedelta

import httpx
from fastapi.testclient import TestClient

from kumo.api.app import create_app
from kumo.data.candle import Candle, Timeframe

HEADERS = {"X-Kumo-Token": "t"}
START = datetime(2024, 1, 2, 23, tzinfo=UTC)  # 18:00 New York, a 4h bar open


class FakeSource:
    """Hourly bars only, like Yahoo; records what was asked."""

    def __init__(self) -> None:
        self.calls: list[Timeframe] = []

    def fetch(
        self, symbol: str, timeframe: Timeframe, start: datetime, end: datetime
    ) -> list[Candle]:
        self.calls.append(timeframe)
        return [Candle(START + timedelta(hours=i), 1, 2, 0.5, 1.5, 10) for i in range(8)]


def get(params: dict[str, object]) -> tuple[FakeSource, httpx.Response]:
    source = FakeSource()
    with TestClient(create_app("t", lambda: source)) as client:
        return source, client.get("/candles", params=params, headers=HEADERS)


def query(timeframe: str, start: int = 0, end: int = 10) -> dict[str, object]:
    return {"symbol": "NVDA", "timeframe": timeframe, "start": start, "end": end}


def test_returns_unix_second_bars() -> None:
    _, response = get(query("1h"))
    bars = response.json()
    assert len(bars) == 8
    assert bars[0] == {
        "ts": int(START.timestamp()),
        "open": 1,
        "high": 2,
        "low": 0.5,
        "close": 1.5,
        "volume": 10,
    }


def test_4h_is_built_from_1h() -> None:
    source, response = get(query("4h"))
    assert source.calls == [Timeframe.H1]
    assert [bar["volume"] for bar in response.json()] == [40, 40]


def test_rejects_empty_range_and_bad_timeframe() -> None:
    assert get(query("1h", start=10, end=10))[1].status_code == 422
    assert get(query("2h"))[1].status_code == 422


class SavedSource:
    """Remembers where each request started."""

    def __init__(self, covered: datetime) -> None:
        self.covered = covered
        self.starts: list[datetime] = []

    def covered_from(self, symbol: str, timeframe: Timeframe) -> datetime:
        return self.covered

    def fetch(
        self, symbol: str, timeframe: Timeframe, start: datetime, end: datetime
    ) -> list[Candle]:
        self.starts.append(start)
        return []


def asked_from(source: SavedSource, timeframe: str, **extra) -> datetime:
    end = int(datetime(2026, 12, 1, tzinfo=UTC).timestamp())
    with TestClient(create_app("t", lambda: source)) as client:
        client.get(
            "/candles",
            params={"symbol": "NVDA", "timeframe": timeframe, "start": end - 86400, "end": end}
            | extra,
            headers={"X-Kumo-Token": "t"},
        )
    return source.starts[-1]


def test_saved_history_older_than_the_request_is_included_when_asked() -> None:
    saved = datetime(2026, 9, 1, tzinfo=UTC)
    assert asked_from(SavedSource(saved), "15m", include_saved=True) == saved
    assert asked_from(SavedSource(saved), "15m") == datetime(2026, 11, 30, tzinfo=UTC)
    # One minute bars are capped at 60 days.
    old = datetime(2025, 1, 1, tzinfo=UTC)
    assert asked_from(SavedSource(old), "1m", include_saved=True) == datetime(
        2026, 10, 2, tzinfo=UTC
    )
