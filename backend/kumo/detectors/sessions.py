from datetime import date, timedelta
from typing import NamedTuple

from kumo.data.candle import Candle
from kumo.data.resample import NEW_YORK


class Session(NamedTuple):
    name: str
    start_hour: int  # New York clock, inclusive
    end_hour: int  # exclusive; below start_hour means the window crosses midnight


class SessionRange(NamedTuple):
    name: str
    day: date  # New York date the session opened on
    first: int  # candle indexes
    last: int
    high: float
    low: float


# ICT killzones in New York time. shortcut: whole hours only, add minutes if a rule needs 08:30.
SESSIONS = (Session("asia", 20, 0), Session("london", 2, 5), Session("new_york", 7, 10))


def _inside(session: Session, hour: int) -> bool:
    if session.start_hour < session.end_hour:
        return session.start_hour <= hour < session.end_hour
    return hour >= session.start_hour or hour < session.end_hour


def find_session_ranges(
    candles: list[Candle], sessions: tuple[Session, ...] = SESSIONS
) -> list[SessionRange]:
    """High and low of each session window, by New York clock so DST needs no special case."""
    ranges: dict[tuple[str, date], SessionRange] = {}
    for index, candle in enumerate(candles):
        local = candle.ts.astimezone(NEW_YORK)
        for session in sessions:
            if not _inside(session, local.hour):
                continue
            crossed = session.end_hour < session.start_hour and local.hour < session.end_hour
            key = (session.name, local.date() - timedelta(days=crossed))
            old = ranges.get(key)
            ranges[key] = (
                SessionRange(
                    session.name,
                    key[1],
                    old.first,
                    index,
                    max(old.high, candle.high),
                    min(old.low, candle.low),
                )
                if old
                else SessionRange(session.name, key[1], index, index, candle.high, candle.low)
            )
    return sorted(ranges.values(), key=lambda found: found.first)
