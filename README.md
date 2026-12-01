# kumo

Native macOS chart and backtester for Smart Money strategies.

Personal research tool. Not financial advice, and no live trading.

## Run it

Needs macOS 26, Xcode (Swift 6.2 or newer) and [uv](https://docs.astral.sh/uv/).

```bash
open "$(app/scripts/bundle.sh | tail -1)"
```

The app starts its own Python backend from `backend/`. It expects the repo at
`~/Desktop/GitHub/kumo`; change that in Settings.

## What it does

- Candles for stocks, futures, crypto and currencies, one chart or two side by side.
- Overlays: fair value gaps, order blocks, structure (BOS, CHoCH), sweeps, equilibrium,
  sessions, news releases and extended hours.
- Drawing tools, saved per symbol.
- TJR's strategy (`docs/STRATEGY_TJR.md`) as trades on the chart and as a backtest with
  costs, an in-sample / out-of-sample split, adjustable rules and CSV export.
- News sentiment per day.

## Keys

| Keys | Does |
|---|---|
| ⌘K | Search symbols |
| ⌘1 to ⌘8 | Timeframe, 1m to 1M |
| ⌘↑ ⌘↓ | Previous or next watchlist symbol |
| ⌘D | Two charts |
| ⌘J | Backtest and sentiment panel |
| ⌥⌘I | Watchlist |
| ⌥-drag | Show past zones in that stretch |
| ⌘, | Settings |

## Know the limits

- Prices come from Yahoo through `yfinance`: unofficial, delayed, and not streaming.
- Yahoo keeps about 30 days of 1m and 60 of 5m and 15m. While open, the app saves your
  watchlist twice a day so history grows; open it every few weeks.
- A backtest on a few dozen days is a handful of trades. It proves nothing yet.
- News release dates are typed into `backend/kumo/strategy/news_days.py` and need extending.
- Sentiment is news tone from GDELT, which is slow and sometimes refuses.

## Credits

- Charts: [Lightweight Charts](https://github.com/tradingview/lightweight-charts) (TradingView)
  and [lightweight-charts-drawing](https://github.com/deepentropy/lightweight-charts-drawing).
- Logos: [Elbstream](https://elbstream.com).
- News tone: [GDELT Project](https://www.gdeltproject.org).

## Develop

Rules and commands are in `CLAUDE.md`, conventions in `CONVENTIONS.md`, scope in
`docs/SCOPE.md`.
