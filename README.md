# kumo

Native macOS chart and backtester for Smart Money strategies.

Personal research tool. Not financial advice, and no live trading.

![kumo showing fair value gaps, order blocks, structure and the trend table](docs/images/hero.png)

## What it does

Candles for stocks, futures, crypto and currencies, with your own watchlist.

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>Zones</h3>
      <p>Fair value gaps, structure breaks and the 0 / 50 / 100% range.</p>
      <img src="docs/images/zones.png" alt="Fair value gaps, structure breaks and equilibrium lines">
    </td>
    <td width="50%" valign="top">
      <h3>Sessions and sweeps</h3>
      <p>London and New York boxes, and which high or low was swept.</p>
      <img src="docs/images/sweeps.png" alt="Session boxes with liquidity sweep lines">
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>TJR's trades</h3>
      <p>Entry, stop and target, drawn where the trade started.</p>
      <img src="docs/images/trade.png" alt="A short trade with its stop and target boxes">
    </td>
    <td valign="top">
      <h3>Backtest</h3>
      <p>Costs, in and out of sample, adjustable rules and CSV export.</p>
      <img src="docs/images/backtest.png" alt="Backtest settings, statistics and equity">
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>News days</h3>
      <p>CPI, PPI, jobs and Fed releases shaded on the chart.</p>
      <img src="docs/images/news.png" alt="A CPI release shaded on a futures chart">
    </td>
    <td valign="top">
      <h3>News sentiment</h3>
      <p>Daily news tone next to the price.</p>
      <img src="docs/images/sentiment.png" alt="Thirty days of news tone above the price">
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>Drawing tools</h3>
      <p>Lines, Fibonacci, shapes and more, styled your way, saved per symbol.</p>
      <img src="docs/images/drawings.png" alt="Fibonacci, trend line and rectangle with the style panel">
    </td>
    <td valign="top">
      <h3>Two charts</h3>
      <p>The same symbol on two timeframes.</p>
      <img src="docs/images/split.png" alt="Daily and 15 minute charts side by side">
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>Search</h3>
      <p>Find any symbol, with logos and filters.</p>
      <img src="docs/images/search.png" alt="Symbol search with type filters">
    </td>
    <td></td>
  </tr>
</table>

## How it fits together

![The Mac app talks to a local Python backend, which reads free public data](docs/images/architecture.svg)

## Run it

Needs macOS 26, Xcode (Swift 6.2 or newer) and [uv](https://docs.astral.sh/uv/).

```bash
open "$(app/scripts/bundle.sh | tail -1)"
```

The app starts its own Python backend from `backend/`. It expects the repo at
`~/Desktop/GitHub/kumo`; change that in Settings.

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
`docs/SCOPE.md`. The strategy is written down in `docs/STRATEGY_TJR.md`.
