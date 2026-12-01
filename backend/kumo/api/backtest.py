from datetime import UTC, datetime

from fastapi import APIRouter, HTTPException, Query, Request
from pydantic import BaseModel

from kumo.api.overlays import Direction
from kumo.api.setups import load_history
from kumo.backtest.engine import Account, Summary, simulate, split_date, summarize
from kumo.backtest.instruments import instrument
from kumo.strategy.tjr import find_setups

router = APIRouter()


class TradeOut(BaseModel):
    direction: Direction  # up is a long
    entry_ts: int
    exit_ts: int
    entry: float
    exit: float
    stop: float
    target: float
    size: int
    pnl: float
    r: float
    out_of_sample: bool


class EquityOut(BaseModel):
    ts: int
    balance: float


class SummaryOut(BaseModel):
    trades: int
    win_rate: float | None
    average_r: float | None
    expectancy: float | None
    profit_factor: float | None
    net_pnl: float
    max_drawdown_pct: float
    equity: list[EquityOut]


class BacktestOut(BaseModel):
    first_ts: int | None  # range of 5m bars tested
    last_ts: int | None
    split_ts: int | None
    in_sample: SummaryOut
    out_of_sample: SummaryOut
    trades: list[TradeOut]
    too_small: int
    still_open: int


@router.get("/backtest")
async def get_backtest(
    request: Request,
    symbol: str,
    end: int,
    balance: float = Query(50_000, gt=0),
    risk_pct: float = Query(1, gt=0, le=100),
    commission: float = Query(2, ge=0),
    slippage_ticks: float = Query(1, ge=0),
) -> BacktestOut:
    """TJR over all the 5m history held. Historical rules, not advice; news days not filtered."""
    try:
        contract = instrument(symbol)
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error)) from error
    daily, setup, entry = load_history(
        request.app.state.source, symbol, datetime.fromtimestamp(end, UTC)
    )
    account = Account(balance, risk_pct, commission, slippage_ticks)
    result = simulate(find_setups(daily, setup, entry, contract.tick), entry, account, contract)
    split = split_date(entry[0].ts, entry[-1].ts) if entry else None
    early = [t for t in result.trades if split and t.entry_ts < split]
    late = result.trades[len(early) :]
    return BacktestOut(
        first_ts=int(entry[0].ts.timestamp()) if entry else None,
        last_ts=int(entry[-1].ts.timestamp()) if entry else None,
        split_ts=int(split.timestamp()) if split else None,
        in_sample=_summary(summarize(early, balance)),
        out_of_sample=_summary(summarize(late, balance)),
        trades=[
            TradeOut(
                **t._asdict()
                | {"entry_ts": int(t.entry_ts.timestamp()), "exit_ts": int(t.exit_ts.timestamp())},
                out_of_sample=t in late,
            )
            for t in result.trades
        ],
        too_small=result.too_small,
        still_open=result.still_open,
    )


def _summary(summary: Summary) -> SummaryOut:
    equity = [EquityOut(ts=int(ts.timestamp()), balance=value) for ts, value in summary.equity]
    return SummaryOut(**summary._asdict() | {"equity": equity})
