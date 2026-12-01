from datetime import UTC, datetime, timedelta

from fastapi.testclient import TestClient

from kumo.api.app import create_app
from kumo.data.candle import Candle, Timeframe
from tests.candles import START, candles


class FakeSource:
    def __init__(self, bars: list[Candle]) -> None:
        self.bars = bars

    def fetch(
        self, symbol: str, timeframe: Timeframe, start: datetime, end: datetime
    ) -> list[Candle]:
        return self.bars


def get_overlays(bars: list[Candle]) -> dict:
    with TestClient(create_app("t", lambda: FakeSource(bars))) as client:
        response = client.get(
            "/overlays",
            params={"symbol": "NVDA", "timeframe": "1h", "start": 0, "end": 10},
            headers={"X-Kumo-Token": "t"},
        )
    assert response.status_code == 200
    return response.json()


def test_gap_is_anchored_to_its_middle_bar_in_unix_seconds() -> None:
    overlays = get_overlays(candles((10, 8), (16, 10), (18, 12)))
    middle = int(START.timestamp()) + 3600
    assert overlays["gaps"] == [
        {
            "ts": middle,
            "first_ts": middle - 3600,
            "direction": "up",
            "low": 10,
            "high": 12,
            "unfilled_low": 10,
            "unfilled_high": 12,
            "dead_ts": None,
            "used_ts": None,
        }
    ]


def test_no_candles_gives_empty_overlays() -> None:
    overlays = get_overlays([])
    assert set(overlays) == {
        "gaps",
        "order_blocks",
        "swings",
        "breaks",
        "sweeps",
        "equilibria",
        "sessions",
        "news",
    }
    assert not any(overlays.values())


def get_trend(bars: list[Candle]) -> dict:
    with TestClient(create_app("t", lambda: FakeSource(bars))) as client:
        response = client.get(
            "/trend",
            params={"symbol": "NVDA", "timeframe": "1h", "start": 0, "end": 10},
            headers={"X-Kumo-Token": "t"},
        )
    assert response.status_code == 200
    return response.json()


def test_trend_is_empty_before_any_break() -> None:
    assert get_trend(candles((10, 8), (11, 9))) == {"direction": None}


def test_gap_size_arrives_as_a_query_string() -> None:
    with TestClient(create_app("t", lambda: FakeSource(candles((10, 8), (14, 11))))) as client:
        params = {"symbol": "NVDA", "timeframe": "1h", "start": 0, "end": 10}
        headers = {"X-Kumo-Token": "t"}
        two = client.get("/overlays", params=params | {"gap_candles": 2}, headers=headers)
        four = client.get("/overlays", params=params | {"gap_candles": 4}, headers=headers)
    assert [g["low"] for g in two.json()["gaps"]] == [10]
    assert four.status_code == 422


def test_news_releases_inside_the_candles_are_listed() -> None:
    bars = candles((10, 8), (11, 9))
    start = datetime(2026, 11, 9, 14, tzinfo=UTC)
    bars = [bars[0]._replace(ts=start), bars[1]._replace(ts=start + timedelta(days=1))]
    (release,) = get_overlays(bars)["news"]
    assert release["name"] == "CPI"
    assert release["start_ts"] == int(datetime(2026, 11, 10, 13, 30, tzinfo=UTC).timestamp())
    assert release["end_ts"] - release["start_ts"] == 1800
