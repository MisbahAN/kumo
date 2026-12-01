"""Turns strategy setups into costed trades and their statistics. Pure functions."""

from bisect import bisect_left
from datetime import datetime
from math import floor
from typing import Literal, NamedTuple

from kumo.backtest.instruments import Instrument
from kumo.data.candle import Candle
from kumo.strategy.tjr import Setup


class Account(NamedTuple):
    balance: float
    risk_pct: float  # of the current balance, per trade
    commission: float  # dollars per side
    slippage_ticks: float  # against us, per side


class Trade(NamedTuple):
    direction: Literal["up", "down"]
    entry_ts: datetime
    exit_ts: datetime
    entry: float  # fill, slippage included
    exit: float
    stop: float
    target: float
    size: int  # contracts or shares
    pnl: float  # dollars after commission
    r: float  # pnl over the money at risk


class Result(NamedTuple):
    trades: list[Trade]
    too_small: int  # setups where the risk budget bought less than one unit
    still_open: int
    balance_needed: float | None  # would have afforded every skipped setup


def simulate(
    setups: list[Setup], bars: list[Candle], account: Account, contract: Instrument
) -> Result:
    """`bars` are the entry-timeframe candles the setups were found on.

    Setups already enter at the next bar's open. A bar reaching both stop and target
    counts as stopped, and a gap through the stop fills at the open.
    """
    times = [bar.ts for bar in bars]
    balance = account.balance
    slip = account.slippage_ticks * contract.tick
    trades: list[Trade] = []
    too_small = still_open = 0
    needed: list[float] = []
    for setup in sorted(setups, key=lambda s: s.entry_ts):
        long = setup.direction == "up"
        sign = 1 if long else -1
        entry = setup.entry + sign * slip
        risk_per_unit = abs(entry - setup.stop) * contract.point_value
        size = floor(balance * account.risk_pct / 100 / risk_per_unit) if risk_per_unit else 0
        if contract.paid_in_full:
            # No borrowing: a tight stop must not buy more than the account holds.
            size = min(size, floor(balance / entry))
        if size < 1:
            too_small += 1
            needed.append(risk_per_unit * 100 / account.risk_pct)
            continue
        found = _exit(bars[bisect_left(times, setup.entry_ts) :], long, setup.stop, setup.target)
        if found is None:
            still_open += 1
            continue
        exit_ts, price = found
        price -= sign * slip
        pnl = sign * (price - entry) * size * contract.point_value - 2 * account.commission
        balance += pnl
        trades.append(
            Trade(
                setup.direction,
                setup.entry_ts,
                exit_ts,
                entry,
                price,
                setup.stop,
                setup.target,
                size,
                pnl,
                pnl / (risk_per_unit * size),
            )
        )
    return Result(trades, too_small, still_open, max(needed, default=None))


def _exit(bars: list[Candle], long: bool, stop: float, target: float):
    for bar in bars:
        if bar.low <= stop if long else bar.high >= stop:
            gapped = bar.open < stop if long else bar.open > stop
            return bar.ts, bar.open if gapped else stop
        if bar.high >= target if long else bar.low <= target:
            return bar.ts, target
    return None


class Summary(NamedTuple):
    trades: int
    win_rate: float | None  # 0 to 1
    average_r: float | None
    expectancy: float | None  # dollars per trade
    profit_factor: float | None  # None without both a win and a loss
    net_pnl: float
    max_drawdown_pct: float
    equity: list[tuple[datetime, float]]  # balance after each exit


def summarize(trades: list[Trade], balance: float) -> Summary:
    """Statistics for one period, starting it from `balance`."""
    equity = []
    running = peak = balance
    worst = 0.0
    for trade in trades:
        running += trade.pnl
        peak = max(peak, running)
        worst = max(worst, (peak - running) / peak * 100)
        equity.append((trade.exit_ts, running))
    wins = sum(t.pnl for t in trades if t.pnl > 0)
    losses = -sum(t.pnl for t in trades if t.pnl < 0)
    count = len(trades)
    return Summary(
        count,
        sum(t.pnl > 0 for t in trades) / count if count else None,
        sum(t.r for t in trades) / count if count else None,
        (running - balance) / count if count else None,
        wins / losses if wins and losses else None,
        running - balance,
        worst,
        equity,
    )


def split_date(first: datetime, last: datetime, in_sample: float = 0.7) -> datetime:
    """Trades entered before this are in-sample, the rest out-of-sample."""
    return first + (last - first) * in_sample
