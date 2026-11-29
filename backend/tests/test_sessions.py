from datetime import UTC, date, datetime, timedelta

from kumo.data.candle import Candle
from kumo.detectors.sessions import Session, find_session_ranges


def hourly(first: datetime, count: int) -> list[Candle]:
    """Candle i has high 10 + i and low i, so a range names its first and last bar."""
    return [Candle(first + timedelta(hours=i), 5, 10 + i, i, 5, 1) for i in range(count)]


def utc_hours(ranges: list, bars: list[Candle], name: str) -> list[tuple[date, int, int]]:
    return [(r.day, bars[r.first].ts.hour, bars[r.last].ts.hour) for r in ranges if r.name == name]


def test_new_york_window_follows_dst() -> None:
    # 07:00-09:59 New York is 12-14 UTC in winter and 11-13 UTC in summer.
    bars = hourly(datetime(2024, 3, 8, tzinfo=UTC), 24 * 4)  # Fri to Mon, DST starts Sun 10th
    found = utc_hours(find_session_ranges(bars), bars, "new_york")
    assert found == [
        (date(2024, 3, 8), 12, 14),
        (date(2024, 3, 9), 12, 14),
        (date(2024, 3, 10), 11, 13),
        (date(2024, 3, 11), 11, 13),
    ]


def test_spring_forward_london_window_loses_the_missing_hour() -> None:
    bars = hourly(datetime(2024, 3, 9, tzinfo=UTC), 24 * 2)
    sizes = {r.day: r.last - r.first + 1 for r in find_session_ranges(bars) if r.name == "london"}
    assert sizes == {date(2024, 3, 9): 3, date(2024, 3, 10): 2}  # 02:00 does not exist on the 10th


def test_fall_back_window_shifts_one_hour_later_in_utc() -> None:
    # DST ends Sun 2024-11-03, when 01:00 repeats. 07:00 New York is 11 UTC, then 12 UTC.
    bars = hourly(datetime(2024, 11, 2, tzinfo=UTC), 24 * 3)
    found = utc_hours(find_session_ranges(bars), bars, "new_york")
    assert found == [
        (date(2024, 11, 2), 11, 13),
        (date(2024, 11, 3), 12, 14),
        (date(2024, 11, 4), 12, 14),
    ]


def test_asia_window_is_dated_by_its_evening() -> None:
    bars = hourly(datetime(2024, 1, 3, 0, tzinfo=UTC), 24)  # starts 19:00 New York on the 2nd
    asia = [r for r in find_session_ranges(bars) if r.name == "asia"]
    assert [(r.day, r.first, r.last) for r in asia] == [(date(2024, 1, 2), 1, 4)]


def test_high_and_low_come_from_the_window_only() -> None:
    bars = hourly(datetime(2024, 1, 2, 11, tzinfo=UTC), 5)  # 06:00-10:00 New York
    (found,) = find_session_ranges(bars, (Session("new_york", 7, 10),))
    assert (found.first, found.last, found.high, found.low) == (1, 3, 13, 1)
