from fastapi.testclient import TestClient

from kumo.api.app import create_app
from kumo.data.symbol_search import SymbolMatch, search_symbols


def test_names_fall_back_and_rows_without_a_symbol_are_dropped() -> None:
    rows = [{"symbol": "AAPL", "shortname": "Apple", "exchDisp": "NASDAQ"}, {"name": "junk"}]
    assert search_symbols("apple", lambda _: rows) == [SymbolMatch("AAPL", "Apple", "NASDAQ", "")]


def get(search, query: str):
    app = create_app("t", lambda: None, search)
    with TestClient(app) as client:
        return client.get("/search", params={"query": query}, headers={"X-Kumo-Token": "t"})


def test_search_returns_matches() -> None:
    response = get(lambda q: [SymbolMatch(q.upper(), "Apple", "NASDAQ", "Equity")], "aapl")
    assert response.json() == [
        {"symbol": "AAPL", "name": "Apple", "exchange": "NASDAQ", "kind": "Equity"}
    ]


def test_yahoo_failure_is_a_bad_gateway() -> None:
    def broken(_: str) -> list[SymbolMatch]:
        raise RuntimeError("rate limited")

    assert get(broken, "aapl").status_code == 502
