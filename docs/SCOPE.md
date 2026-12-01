# Scope

**kumo:** a lightweight native macOS app that feels like Apple made TradingView. Type a ticker, see candles, toggle Smart Money overlays, and backtest TJR's strategy honestly.

## Goals
1. See how far an AI-orchestrated project can go, steered from a phone.
2. Find out if TJR/ICT trading works once the rules are precise, with fees, slippage and no look-ahead.
3. Clean, minimal code that reads hand-written.

## Not goals
- Live trading or broker connections.
- Real-time or paid data (for now).
- App Store release.
- Anything that costs money. Everything stays free.

## Decisions so far
- **Private repo, always.** Transcripts and keys live here.
- **macOS 26 (Tahoe) only.** Misbah's Mac runs 26.7; newest design language, no back-compat code.
- **Look and feel: a TradingView clone.** Drawing rail left, chart center, watchlist right, symbol search in the toolbar.
- **Light mode only for now.** Candles blue/black by default, with a green/red option.
- **Tickers to start:** `NVDA`, `MU`, `ES=F` (S&P 500), `NQ=F` (Nasdaq 100). Futures because TJR trades them and they trade nearly 24h; `^GSPC` / `^NDX` stay one search away.
- **Timeframes:** 1M, 1W, 1D, 4h, 1h, 15m, 5m, 1m. 4h is resampled from 1h (Yahoo has no 4h).
- **No extra indicators.** Only what TJR uses: trend, BOS, FVGs, order blocks, liquidity.
- **TJR rules:** from his Boot Camp playlist (`research/tjr-bootcamp.md`) plus our own research. TJR is the only built-in strategy; custom rules come later.
- **Entry timeframe:** whatever TJR teaches, confirmed during research.
- **Backtest settings** (balance, risk, commission, slippage) are set in the app before each run.
- **Daily summary** posted in the project chat.
- **Sentiment source:** decided when we port the Reddit analyzer.

## v1
- **Ticker search** (any Yahoo Finance symbol) and a **saved watchlist**.
- **Chart:** candles, pan, zoom, crosshair, all timeframes above.
- **Layouts:** one chart, or several side by side (e.g. 4h + 5m).
- **Drawing tools:** the full TradingView set (trendlines, rays, boxes, fib, measure, text...). Biggest chart risk, see Architecture.
- **Overlays,** each toggleable with its own settings:
  - Fair Value Gaps
  - Order blocks
  - Liquidity sweeps (session highs/lows, equal highs/lows)
  - Market structure: trend, swings, BOS, CHoCH/MSS
  - Sessions and killzones (Asia, London, New York), in New York time
  - One switch per overlay: **this timeframe only** (default) or **also higher timeframes**.
- **Backtest panel:**
  - TJR strategy, parameters in the inspector. Long and short.
  - Balance, risk per trade, commission, slippage set before each run.
  - Fills: market order at the **next bar's open**, so no look-ahead.
  - Default costs: **$2 commission and 1 tick slippage per side.** Errs pessimistic, so a strategy has to beat real-ish costs.
  - **70/30 in-sample / out-of-sample split by date** from day one, both shown side by side.
  - Trades drawn on the chart (entry, stop, target).
  - Summary: trades, win rate, average R, expectancy, profit factor, max drawdown, equity curve. Trade count next to every metric.
  - **Export trades to CSV.**
- **Data:** history cached on the Mac and topped up daily, so 1m/5m grows past Yahoo's limits. Extended hours for stocks shown shaded.
- **Sentiment panel:** daily score and post count for the current ticker. Presets 1d, 7d, 30d, custom.

## Later
- Bar replay.
- No-code strategy builder from detectors and rules.
- Walk-forward / out-of-sample testing and parameter sweeps.
- Better data provider (only if a free one is good enough).
- Live candles and macOS notifications when a setup forms.
- TradingView webhooks and Pine Script cross-check (needs a paid plan, so likely never).
- Menu bar widget, maybe an iOS companion.
- Friends release: signed `.app` with Python bundled. Notarization needs a paid Apple account, so ask first.

## Starting architecture (changes when reality pushes back)
- **App:** SwiftUI (`NavigationSplitView`, inspector, toolbar). Chart in a `WKWebView`.
- **Chart (decided at phase 5, all free):**
  - TradingView Lightweight Charts (Apache-2.0): TradingView's look, but **no drawing tools**, so we'd build them.
  - LuxAlgo Vela (Apache-2.0): ships drawing tools. Strong candidate given the full drawing set.
  - TradingView Advanced Charts: has everything, free, but licensed only for public websites after an application. Likely ruled out.
- **Backend:** Python, FastAPI on `127.0.0.1` with a random port and a per-launch token. Started by the app.
- **Data:** yfinance behind a `CandleSource` protocol, cached in SQLite so history grows past Yahoo's limits.
- **Core logic:** pure functions for detectors, strategies and the backtest engine. I/O only at the edges.

## Data limits (yfinance, recheck when building)
- 1m: ~30 days back. 5m/15m: ~60 days. 1h: ~730 days. 1D and up: full history.
- Unofficial and rate-limited, so wrap, retry and cache.
- Futures are continuous contracts with rollover jumps; flagged in the UI, not fixed in v1.

## Roadmap
0. **Foundations:** repo, docs, CI guard, Python tooling and CI.
1. **Data:** `Candle`, `CandleSource`, yfinance with chunked fetching, SQLite cache, resampling, recorded fixtures.
2. **Detectors:** structure, FVG, order blocks, sweeps, sessions. Each fully tested.
3. **API:** FastAPI endpoints for candles and overlays, token auth.
4. **App shell:** SwiftUI window, sidebar, inspector, backend process, Swift CI.
5. **Chart:** Lightweight Charts, overlays drawn as zones, dark/light.
6. **TJR research:** transcripts → `docs/STRATEGY_TJR.md`.
7. **Backtester:** engine, TJR strategy, metrics, trades on the chart, settings in the app.
8. **Sentiment:** port the Reddit analyzer, pick a free source.
9. **Polish:** multi-chart layouts, performance, shortcuts, settings, error states, icon.
10. **Friends release:** bundled `.app` (ask before paid signing).

## Risks
- yfinance can break any time. Cache + `CandleSource` are the defence.
- Reddit's API is closing (new access stopped Oct 31, 2026). Sentiment needs another free source.
- macOS CI minutes cost money on private repos. Swift CI only runs on PRs touching `app/`; if it would cost anything, we build locally instead.
- ICT/TJR rules are loose, and tweaking parameters on 60 days of data overfits. Results always show sample size.
