from datetime import datetime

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
