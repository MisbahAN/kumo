from datetime import date, time, timedelta
from typing import NamedTuple

from kumo.data.candle import Candle
from kumo.data.resample import NEW_YORK


class Session(NamedTuple):
    name: str
    start: time  # New York clock, inclusive; a bar belongs if it opens inside the window
    end: time  # exclusive; before start means the window crosses midnight


class SessionRange(NamedTuple):
    name: str
    day: date  # New York date the session opened on
    first: int  # candle indexes
    last: int
    high: float
    low: float


# Asia and London are liquidity ranges (ICT hours). ny_open is TJR's trading window.
SESSIONS = (
    Session("asia", time(20), time(0)),
    Session("london", time(2), time(5)),
    Session("ny_open", time(9, 30), time(11)),
)


def _inside(session: Session, clock: time) -> bool:
    if session.start < session.end:
        return session.start <= clock < session.end
    return clock >= session.start or clock < session.end


def find_session_ranges(
    candles: list[Candle], sessions: tuple[Session, ...] = SESSIONS
) -> list[SessionRange]:
    """High and low of each session window, by New York clock so DST needs no special case."""
    ranges: dict[tuple[str, date], SessionRange] = {}
    for index, candle in enumerate(candles):
        local = candle.ts.astimezone(NEW_YORK)
        for session in sessions:
            if not _inside(session, local.time()):
                continue
            crossed = session.end < session.start and local.time() < session.end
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
