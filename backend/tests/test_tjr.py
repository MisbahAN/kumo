from datetime import UTC, date, datetime, time, timedelta

from kumo.data.candle import Candle
from kumo.strategy.news_days import NEWS_DAYS
from kumo.strategy.tjr import Rules, Setup, find_setups
from tests.candles import candles

OPEN = datetime(2024, 1, 2, 13, 0, tzinfo=UTC)  # 08:00 New York


def at(start: datetime, step: timedelta, *rows: tuple[float, ...]) -> list[Candle]:
    return [c._replace(ts=start + i * step) for i, c in enumerate(candles(*rows))]


# A daily close above a swing high: bias is up.
DAILY_UP = at(
    datetime(2023, 12, 26, 5, tzinfo=UTC),
    timedelta(days=1),
    (10, 12, 9, 11),
    (11, 11.5, 9.5, 10),
    (10, 13, 10, 12.5),
)
SETUP_15M = at(
    OPEN,
    timedelta(minutes=15),
    (110, 120, 109, 119),
    (119, 119.5, 105, 105),  # swing high 120, the later target
    (105, 106, 104, 104.5),
    (104.5, 105, 103, 104.8),  # swing low 103
    (104.8, 108, 104.6, 107),
    (107, 107.5, 105, 105.5),  # swing high 108
    (105.5, 105.8, 104, 104.2),
    (104.2, 104.4, 102, 103.5),  # sweeps 103
    (103.5, 106, 103.4, 105.8),
    (105.8, 109.5, 105.6, 109),  # closes above 108 at 10:30; gap 104.4 to 105.6
)
ENTRY_START = datetime(2024, 1, 2, 15, 30, tzinfo=UTC)
PULLBACK = [
    (109, 109.2, 106.5, 107),  # not back to the gap yet
    (105, 106, 104.8, 105.5),  # closes up inside the gap: signal
    (105.6, 106, 105, 105.8),  # entry at this open
]


def setups(last: tuple[float, ...], daily: list[Candle] = DAILY_UP) -> list[Setup]:
    entry = at(ENTRY_START, timedelta(minutes=5), *PULLBACK, last)
    return find_setups(daily, SETUP_15M, entry, tick_size=0.25)


def test_long_after_sweep_break_and_pullback() -> None:
    assert setups((105.8, 121, 105.7, 120)) == [
        Setup(
            "up",
            ENTRY_START + timedelta(minutes=10),
            105.6,
            101.5,  # two ticks under the sweep low
            120,
            ENTRY_START + timedelta(minutes=15),
        )
    ]


def test_trade_stays_open_until_stop_or_target() -> None:
    assert setups((105.8, 107, 105.7, 106))[0].end_ts is None


def test_no_daily_bias_means_no_trade() -> None:
    assert setups((105.8, 121, 105.7, 120), daily=[]) == []


def test_later_bars_do_not_change_the_trade() -> None:
    calm = setups((105.8, 107, 105.7, 106))[0]
    crash = setups((105.8, 106, 60, 61))[0]
    assert calm[:5] == crash[:5]


def test_no_trade_on_a_skipped_news_day() -> None:
    entry = at(ENTRY_START, timedelta(minutes=5), *PULLBACK, (105.8, 121, 105.7, 120))
    skipped = {date(2024, 1, 2)}
    assert find_setups(DAILY_UP, SETUP_15M, entry, 0.25, skipped) == []


def test_known_news_days() -> None:
    assert {date(2026, 10, 28), date(2026, 11, 6), date(2026, 11, 10)} <= NEWS_DAYS
    assert date(2026, 11, 9) not in NEWS_DAYS


def test_at_the_break_enters_the_next_open_without_a_pullback() -> None:
    entry = at(ENTRY_START, timedelta(minutes=5), *PULLBACK, (105.8, 107, 105.7, 106))
    assert find_setups(DAILY_UP, SETUP_15M, entry, 0.25, entry_model="bos") == [
        Setup("up", ENTRY_START, 109, 101.5, 120, None)
    ]


def test_at_the_break_needs_the_next_bar_not_a_later_one() -> None:
    entry = at(ENTRY_START + timedelta(minutes=10), timedelta(minutes=5), *PULLBACK)
    assert find_setups(DAILY_UP, SETUP_15M, entry, 0.25, entry_model="bos") == []


def test_each_rule_changes_the_trade() -> None:
    entry = at(ENTRY_START, timedelta(minutes=5), *PULLBACK, (105.8, 107, 105.7, 106))

    def found(**changes) -> list[Setup]:
        return find_setups(DAILY_UP, SETUP_15M, entry, 0.25, rules=Rules(**changes))

    assert found()[0].stop == 101.5
    assert found(stop_buffer_ticks=8)[0].stop == 100
    assert found(min_reward_to_risk=10) == []
    assert found(window_end=time(10, 30)) == []  # the break closes at 10:30
