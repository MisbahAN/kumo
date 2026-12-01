"""Daily news sentiment from the GDELT project (gdeltproject.org, free to use with credit).

GDELT scores each article's tone; this keeps the daily average and the article count. It
refuses often, so requests are retried and results are stored.
"""

import json
import re
import sqlite3
import ssl
import time
import urllib.parse
import urllib.request
from collections.abc import Callable
from datetime import UTC, date, datetime, timedelta
from typing import NamedTuple

import certifi

URL = "https://api.gdeltproject.org/api/v2/doc/doc"
WAITS = (6, 12, 24)  # seconds between attempts; GDELT asks for one request per 5
FRESH_FOR = timedelta(hours=6)

# Futures and indices are written about by their index, not their ticker.
SYMBOL_TO_TERM = {
    "ES=F": "S&P 500",
    "MES=F": "S&P 500",
    "^GSPC": "S&P 500",
    "NQ=F": "Nasdaq 100",
    "MNQ=F": "Nasdaq 100",
    "^NDX": "Nasdaq 100",
    "YM=F": "Dow Jones",
    "^DJI": "Dow Jones",
    "RTY=F": "Russell 2000",
    "GC=F": "gold prices",
    "CL=F": "oil prices",
}
_SUFFIXES = re.compile(
    r"[,.]?\s+(inc|incorporated|corporation|corp|company|co|ltd|limited|plc|class [a-z]|etf"
    r"|trust|holdings)\.?$",
    re.IGNORECASE,
)


class DaySentiment(NamedTuple):
    day: date
    tone: float  # average article tone; below zero is negative, rarely past 10 either way
    articles: int


def search_term(symbol: str, name: str) -> str:
    """What news calls it: an index for futures, else the company without 'Inc.' and such."""
    if symbol in SYMBOL_TO_TERM:
        return SYMBOL_TO_TERM[symbol]
    cleaned = name.strip()
    while (shorter := _SUFFIXES.sub("", cleaned)) != cleaned:
        cleaned = shorter
    return cleaned or symbol


type Get = Callable[[str], str]


def _http_get(url: str) -> str:
    # Python from python.org on a Mac has no certificates of its own, so name them.
    context = ssl.create_default_context(cafile=certifi.where())
    with urllib.request.urlopen(url, timeout=40, context=context) as response:
        return response.read().decode("utf-8")


def _series(term: str, mode: str, get: Get, sleep: Callable[[float], None]) -> dict[date, float]:
    query = urllib.parse.urlencode(
        {
            "query": f'"{term}" sourcelang:english',
            "mode": mode,
            "timespan": "3m",
            "format": "json",
        }
    )
    for wait in (*WAITS, None):
        try:
            data = json.loads(get(f"{URL}?{query}"))
            points = data["timeline"][0]["data"]
            return {datetime.strptime(p["date"][:8], "%Y%m%d").date(): p["value"] for p in points}
        except (OSError, ValueError, KeyError, IndexError):
            # Refusals arrive as HTTP errors or as a sentence instead of JSON.
            if wait is None:
                raise
            sleep(wait)
    raise AssertionError("unreachable")


def fetch_days(
    term: str, get: Get = _http_get, sleep: Callable[[float], None] = time.sleep
) -> list[DaySentiment]:
    """The last three months, oldest first; days without articles are left out."""
    counts = _series(term, "timelinevolraw", get, sleep)
    sleep(WAITS[0])
    tones = _series(term, "timelinetone", get, sleep)
    return [
        DaySentiment(day, tones[day], int(counts[day])) for day in sorted(tones) if counts.get(day)
    ]


class SentimentStore:
    """Keeps what was fetched, so GDELT only has to answer once in a while and history
    grows past its three months. Opens per call: requests run on worker threads."""

    def __init__(self, path: str) -> None:
        self._path = path
        with self._open() as db:
            db.execute(
                "CREATE TABLE IF NOT EXISTS sentiment (term TEXT, day TEXT, tone REAL,"
                " articles INTEGER, PRIMARY KEY (term, day))"
            )
            db.execute(
                "CREATE TABLE IF NOT EXISTS sentiment_fetch (term TEXT PRIMARY KEY, at TEXT)"
            )

    def _open(self) -> sqlite3.Connection:
        return sqlite3.connect(self._path)

    def fetched_at(self, term: str) -> datetime | None:
        with self._open() as db:
            row = db.execute("SELECT at FROM sentiment_fetch WHERE term=?", (term,)).fetchone()
        return datetime.fromisoformat(row[0]) if row else None

    def days(self, term: str) -> list[DaySentiment]:
        with self._open() as db:
            rows = db.execute(
                "SELECT day, tone, articles FROM sentiment WHERE term=? ORDER BY day", (term,)
            ).fetchall()
        return [DaySentiment(date.fromisoformat(day), tone, count) for day, tone, count in rows]

    def put(self, term: str, days: list[DaySentiment], at: datetime) -> None:
        with self._open() as db:
            db.executemany(
                "INSERT OR REPLACE INTO sentiment VALUES (?,?,?,?)",
                [(term, d.day.isoformat(), d.tone, d.articles) for d in days],
            )
            db.execute(
                "INSERT OR REPLACE INTO sentiment_fetch VALUES (?,?)", (term, at.isoformat())
            )


class NewsSentiment:
    def __init__(
        self,
        store: SentimentStore,
        fetch: Callable[[str], list[DaySentiment]] = fetch_days,
        now: Callable[[], datetime] = lambda: datetime.now(UTC),
    ) -> None:
        self._store = store
        self._fetch = fetch
        self._now = now

    def days(self, term: str) -> tuple[list[DaySentiment], bool]:
        """Stored and new days; True if GDELT refused and these are older ones."""
        at = self._store.fetched_at(term)
        if at and self._now() - at < FRESH_FOR:
            return self._store.days(term), False
        try:
            found = self._fetch(term)
        except Exception:
            if at is None:
                raise
            return self._store.days(term), True
        self._store.put(term, found, self._now())
        return self._store.days(term), False
