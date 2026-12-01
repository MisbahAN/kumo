import json
from datetime import UTC, date, datetime, timedelta
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from kumo.api.app import create_app
from kumo.data.news_sentiment import (
    DaySentiment,
    NewsSentiment,
    SentimentStore,
    fetch_days,
    search_term,
)

NOW = datetime(2026, 12, 1, 12, tzinfo=UTC)


def reply(*values: float) -> str:
    data = [{"date": f"202611{day:02}T000000Z", "value": v} for day, v in enumerate(values, 1)]
    return json.dumps({"timeline": [{"data": data}]})


def test_days_pair_tone_with_count_and_skip_empty_ones() -> None:
    answers = ["Please limit requests", reply(10, 0), reply(-1.5, 0)]
    waits: list[float] = []
    found = fetch_days("Nvidia", lambda _: answers.pop(0), waits.append)
    assert found == [DaySentiment(date(2026, 11, 1), -1.5, 10)]
    assert waits == [6, 6]  # one retry after the refusal, one pause between the two series


def test_gives_up_after_the_last_retry() -> None:
    with pytest.raises(ValueError):
        fetch_days("Nvidia", lambda _: "busy", lambda _: None)


@pytest.mark.parametrize(
    ("symbol", "name", "term"),
    [
        ("NVDA", "NVIDIA Corporation", "NVIDIA"),
        ("GOOG", "Alphabet Inc. Class C", "Alphabet"),
        ("MU", "Micron Technology, Inc.", "Micron Technology"),
        ("ES=F", "E-mini S&P 500 Futures", "S&P 500"),
        ("ZZZ", "", "ZZZ"),
    ],
)
def test_search_term(symbol: str, name: str, term: str) -> None:
    assert search_term(symbol, name) == term


def make(tmp_path: Path, answers: list, at: datetime) -> NewsSentiment:
    def fetch(_: str) -> list[DaySentiment]:
        answer = answers.pop(0)
        if isinstance(answer, Exception):
            raise answer
        return answer

    return NewsSentiment(SentimentStore(str(tmp_path / "s.sqlite")), fetch, lambda: at)


def test_stored_days_are_reused_then_kept_when_gdelt_refuses(tmp_path: Path) -> None:
    day = DaySentiment(date(2026, 11, 30), 1.0, 5)
    assert make(tmp_path, [[day]], NOW).days("x") == ([day], False)
    assert make(tmp_path, [], NOW + timedelta(hours=1)).days("x") == ([day], False)
    later = make(tmp_path, [OSError("429")], NOW + timedelta(days=1))
    assert later.days("x") == ([day], True)


def test_endpoint_says_so_when_nothing_is_stored(tmp_path: Path) -> None:
    sentiment = make(tmp_path, [OSError("429")], NOW)
    app = create_app("t", lambda: None, sentiment=sentiment)
    with TestClient(app) as client:
        response = client.get(
            "/sentiment", params={"symbol": "NVDA"}, headers={"X-Kumo-Token": "t"}
        )
    assert response.status_code == 502
