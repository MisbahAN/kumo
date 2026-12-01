from collections.abc import Callable
from typing import NamedTuple

import yfinance as yf


class SymbolMatch(NamedTuple):
    symbol: str
    name: str
    exchange: str
    kind: str  # Equity, Futures, ETF, Index...


type Quotes = Callable[[str], list[dict]]


def _yahoo_quotes(query: str) -> list[dict]:
    return yf.Search(query, max_results=10, news_count=0).quotes


def search_symbols(query: str, quotes: Quotes = _yahoo_quotes) -> list[SymbolMatch]:
    """Yahoo symbols matching a ticker or a company name, best first."""
    return [
        SymbolMatch(
            quote["symbol"],
            quote.get("longname") or quote.get("shortname") or "",
            quote.get("exchDisp", ""),
            quote.get("typeDisp", ""),
        )
        for quote in quotes(query)
        if "symbol" in quote
    ]
