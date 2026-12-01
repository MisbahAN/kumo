from datetime import timedelta

import pytest

from kumo.backtest.engine import Account, simulate, split_date, summarize
from kumo.backtest.instruments import Instrument, instrument
from kumo.strategy.tjr import Setup
from tests.candles import START, candles

ACCOUNT = Account(balance=10_000, risk_pct=1, commission=2, slippage_ticks=1)
SHARE = Instrument(0.01, 1)


def long_at(bar: int, entry: float = 100, stop: float = 99, target: float = 103) -> Setup:
    return Setup("up", START + timedelta(hours=bar), entry, stop, target, None)


def test_winner_pays_slippage_and_commission_on_both_sides() -> None:
    bars = candles((100, 101, 99.5, 100.5), (100.5, 103.5, 100, 103))
    (trade,) = simulate([long_at(0)], bars, ACCOUNT, SHARE).trades
    assert (trade.entry, trade.exit) == (100.01, pytest.approx(102.99))
    assert trade.size == 99  # $100 at risk over $1.01 a share
    assert trade.pnl == pytest.approx(2.98 * 99 - 4)
    assert trade.r == pytest.approx(trade.pnl / (1.01 * 99))


def test_stop_wins_when_one_bar_reaches_both() -> None:
    bars = candles((100, 104, 98, 101))
    assert simulate([long_at(0)], bars, ACCOUNT, SHARE).trades[0].exit == pytest.approx(98.99)


def test_gap_through_the_stop_fills_at_the_open() -> None:
    bars = candles((100, 101, 99.5, 100), (97, 98, 96, 97.5))
    assert simulate([long_at(0)], bars, ACCOUNT, SHARE).trades[0].exit == pytest.approx(96.99)


def test_short_loses_when_price_rises() -> None:
    setup = Setup("down", START, 100, 101, 97, None)
    (trade,) = simulate([setup], candles((100, 101.5, 99, 101)), ACCOUNT, SHARE).trades
    assert trade.pnl < 0
    assert (trade.entry, trade.exit) == (99.99, pytest.approx(101.01))


def test_unaffordable_and_open_trades_are_counted_not_traded() -> None:
    es = Instrument(0.25, 50)  # a 10 point stop costs $500 a contract
    bars = candles((100, 101, 99.5, 100))
    skipped = simulate([long_at(0, stop=90, target=130)], bars, ACCOUNT, es)
    assert skipped.too_small == 1
    assert skipped.balance_needed == pytest.approx(10.25 * 50 * 100)  # 1% must cover one
    assert simulate([long_at(0)], bars, ACCOUNT, SHARE).still_open == 1


def test_summary_and_drawdown() -> None:
    bars = candles((100, 103.5, 99.5, 103), (100, 101, 98, 99), (100, 101, 98, 99))
    trades = simulate([long_at(0), long_at(1), long_at(2)], bars, ACCOUNT, SHARE).trades
    summary = summarize(trades, ACCOUNT.balance)
    assert summary.trades == 3
    assert summary.win_rate == pytest.approx(1 / 3)
    assert summary.net_pnl == pytest.approx(sum(t.pnl for t in trades))
    assert summary.profit_factor == pytest.approx(trades[0].pnl / -(trades[1].pnl + trades[2].pnl))
    peak = ACCOUNT.balance + trades[0].pnl
    assert summary.max_drawdown_pct == pytest.approx(-(trades[1].pnl + trades[2].pnl) / peak * 100)


def test_no_trades_have_no_ratios() -> None:
    summary = summarize([], 10_000)
    assert (summary.trades, summary.win_rate, summary.profit_factor, summary.net_pnl) == (
        0,
        None,
        None,
        0,
    )


def test_split_is_by_date() -> None:
    assert split_date(START, START + timedelta(days=10)) == START + timedelta(days=7)


def test_unknown_futures_are_refused() -> None:
    assert instrument("NVDA").point_value == 1
    assert instrument("ES=F").point_value == 50
    with pytest.raises(ValueError):
        instrument("ZB=F")


def test_a_tight_stop_cannot_buy_more_shares_than_the_cash() -> None:
    bars = candles((100, 103.5, 99.99, 103))
    share = instrument("NVDA")
    (trade,) = simulate([long_at(0, stop=99.95)], bars, ACCOUNT, share).trades
    assert trade.size == 99  # risk alone would allow 1,666


def test_futures_are_not_capped_by_cash() -> None:
    bars = candles((5000, 5030, 4999, 5020))
    setup = long_at(0, entry=5000, stop=4998, target=5020)
    rich = ACCOUNT._replace(balance=50_000)
    (trade,) = simulate([setup], bars, rich, instrument("ES=F")).trades
    assert trade.size == 4  # 4 contracts is $1M of index on margin
