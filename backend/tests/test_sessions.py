from datetime import UTC, date, datetime, time, timedelta

from kumo.data.candle import Candle
from kumo.detectors.sessions import Session, find_session_ranges


def hourly(first: datetime, count: int, step: timedelta = timedelta(hours=1)) -> list[Candle]:
    """Candle i has high 10 + i and low i, so a range names its first and last bar."""
    return [Candle(first + i * step, 5, 10 + i, i, 5, 1) for i in range(count)]


def utc_clock(ranges: list, bars: list[Candle], name: str) -> list[tuple[date, str, str]]:
    return [
        (r.day, f"{bars[r.first].ts:%H:%M}", f"{bars[r.last].ts:%H:%M}")
        for r in ranges
        if r.name == name
    ]


def test_ny_open_window_follows_dst() -> None:
    # 09:30-10:59 New York is 14:30-15:30 UTC in winter and 13:30-14:30 UTC in summer.
    bars = hourly(datetime(2024, 3, 8, tzinfo=UTC), 24 * 4 * 2, timedelta(minutes=30))
    found = utc_clock(find_session_ranges(bars), bars, "ny_open")  # DST starts Sun 10th
    assert found == [
        (date(2024, 3, 8), "14:30", "15:30"),
        (date(2024, 3, 9), "14:30", "15:30"),
        (date(2024, 3, 10), "13:30", "14:30"),
        (date(2024, 3, 11), "13:30", "14:30"),
    ]


def test_ny_open_starts_at_half_past_and_excludes_eleven() -> None:
    first = datetime(2024, 1, 2, 14, tzinfo=UTC)  # 09:00 New York
    bars = hourly(first, 10, timedelta(minutes=15))  # 09:00 to 11:15
    (found,) = [r for r in find_session_ranges(bars) if r.name == "ny_open"]
    assert (found.first, found.last) == (2, 7)  # bars at 09:30 .. 10:45


def test_spring_forward_london_window_loses_the_missing_hour() -> None:
    bars = hourly(datetime(2024, 3, 9, tzinfo=UTC), 24 * 2)
    sizes = {r.day: r.last - r.first + 1 for r in find_session_ranges(bars) if r.name == "london"}
    assert sizes == {date(2024, 3, 9): 3, date(2024, 3, 10): 2}  # 02:00 does not exist on the 10th


def test_fall_back_window_shifts_one_hour_later_in_utc() -> None:
    # DST ends Sun 2024-11-03, when 01:00 repeats.
    bars = hourly(datetime(2024, 11, 2, tzinfo=UTC), 24 * 3 * 2, timedelta(minutes=30))
    found = utc_clock(find_session_ranges(bars), bars, "ny_open")
    assert found == [
        (date(2024, 11, 2), "13:30", "14:30"),
        (date(2024, 11, 3), "14:30", "15:30"),
        (date(2024, 11, 4), "14:30", "15:30"),
    ]


def test_asia_window_is_dated_by_its_evening() -> None:
    bars = hourly(datetime(2024, 1, 3, 0, tzinfo=UTC), 24)  # starts 19:00 New York on the 2nd
    asia = [r for r in find_session_ranges(bars) if r.name == "asia"]
    assert [(r.day, r.first, r.last) for r in asia] == [(date(2024, 1, 2), 1, 4)]


def test_high_and_low_come_from_the_window_only() -> None:
    bars = hourly(datetime(2024, 1, 2, 11, tzinfo=UTC), 5)  # 06:00-10:00 New York
    (found,) = find_session_ranges(bars, (Session("window", time(7), time(10)),))
    assert (found.first, found.last, found.high, found.low) == (1, 3, 13, 1)
