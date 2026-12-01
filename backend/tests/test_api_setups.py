from datetime import datetime

from fastapi.testclient import TestClient

from kumo.api.app import create_app
from kumo.data.candle import Candle, Timeframe


class RecordingSource:
    def __init__(self) -> None:
        self.asked: list[tuple[Timeframe, int]] = []

    def covered_from(self, symbol: str, timeframe: Timeframe) -> datetime | None:
        return None

    def fetch(
        self, symbol: str, timeframe: Timeframe, start: datetime, end: datetime
    ) -> list[Candle]:
        self.asked.append((timeframe, (end - start).days))
        return []


def test_setups_load_bias_setup_and_entry_timeframes() -> None:
    source = RecordingSource()
    with TestClient(create_app("t", lambda: source)) as client:
        response = client.get(
            "/setups",
            params={"symbol": "NVDA", "end": 1_700_000_000},
            headers={"X-Kumo-Token": "t"},
        )
    assert response.json() == []
    assert source.asked == [(Timeframe.D1, 730), (Timeframe.M15, 59), (Timeframe.M5, 59)]


def test_backtest_without_data_is_empty_and_unknown_futures_are_refused() -> None:
    with TestClient(create_app("t", RecordingSource)) as client:
        headers = {"X-Kumo-Token": "t"}
        empty = client.get(
            "/backtest", params={"symbol": "NVDA", "end": 1_700_000_000}, headers=headers
        ).json()
        unknown = client.get(
            "/backtest", params={"symbol": "ZB=F", "end": 1_700_000_000}, headers=headers
        )
    assert (empty["trades"], empty["split_ts"], empty["in_sample"]["trades"]) == ([], None, 0)
    assert unknown.status_code == 422
