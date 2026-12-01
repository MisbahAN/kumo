# TJR strategy

The rules kumo backtests as "TJR". Built from TJR's Boot Camp playlist (transcripts and notes in `research/transcripts/`) plus ICT definitions where he is silent. Sources read as `day-NN mm:ss`.

Each rule has a testable definition, its source, and its ambiguities. Ambiguous rules are parameters (table at the end). Defaults confirmed by Misbah on 2026-11-29.

Notation: `c[i]` is candle `i`, with `open`, `high`, `low`, `close`. Up candle: `close > open`. Down candle: `close < open`. Times are New York.

## The strategy in one paragraph

Take the daily bias from daily market structure. During the first 90 minutes after the NYSE open, wait for price to sweep liquidity against the bias, then break structure in the bias direction. Enter on that break, or on the pullback into the order block or fair value gap the move left behind, ideally in discount (longs) or premium (shorts). Stop beyond the sweep. Target the nearest opposing liquidity. One trade a day. (day-29 17:56, day-30 3:08, day-35 7:16)

## 1. Building blocks

### 1.1 Swing high and low

- **TJR:** a high is an up candle followed by a down candle; its price is the higher of the two highs. A low is a down candle followed by an up candle; its price is the lower of the two lows. (day-06 2:20, 4:30)
- **Testable:** high at `i` if `c[i-1]` is up and `c[i]` is down; price `max(c[i-1].high, c[i].high)`, index of that candle. Known at the close of `c[i]`. Low mirrors it.
- **Ambiguities:**
  - Dojis (`close == open`) are not covered. Default: a doji is neither up nor down, so it makes no swing.
  - For liquidity he only uses *prominent* swings, judged by eye (day-12 3:58). Not testable as stated; see 1.4.
- **kumo today:** fractal swings, `strength=2` (higher than 2 bars each side). Different rule, confirmed 2 bars later, and ignores candle colour. Decision: two-candle by default, fractal kept as an option.

### 1.2 Trend

- **TJR:** uptrend = higher highs and higher lows; downtrend = lower highs and lower lows; otherwise consolidation. (day-04 2:27, 12:24)
- **Testable:** trend = direction of the last break in 1.3. Before the first break, no trend.

### 1.3 Break of structure (BOS)

- **TJR:** a *candle close* beyond the most recent swing. A wick does not count. In an uptrend you only watch the lows; in a downtrend only the highs. A close below the most recent low turns the trend down. (day-06 7:54, 8:54, 12:42, 14:40)
- **Testable:** bearish BOS at `i` if trend is up (or none) and `c[i].close < L.price`, where `L` is the most recent confirmed low before `i`. Bullish mirrors it. Each swing breaks once.
- **Wicks (Misbah, 2026-12-01):** a wick through that level which closes back is a sweep, and its tip becomes the level to close past. Mirrored for highs and lows.
- **Naming:** TJR's "break of structure" is the trend *flip*, which ICT calls CHoCH/MSS. A close past the latest high in an uptrend is just a new higher high to him. So the strategy uses kumo's `choch` breaks (plus the first-ever break).
- **Ambiguities:** "most recent" means the latest confirmed swing of that side, even if an older one is more extreme (day-06 18:23). Matches kumo.

### 1.4 Liquidity and sweeps

- **TJR:** liquidity rests above highs and below lows (day-10 2:40). A sweep is price trading beyond a high or low *without closing beyond it* (day-06 23:45). It means orders may have filled; it is not an entry on its own (day-08 7:10, day-12 6:39).
- **Testable:** a level is a swing high/low (1.1), or a session high/low. Sweep of high `H` at `i`: `c[i].high > H` and `c[i].close <= H`, on the first candle that trades through `H`. Low mirrors it.
- **Ambiguities:**
  - "Prominent" is by eye. Default: any swing on the setup timeframe, plus Asia and London session highs/lows, which he marks before the NY open (day-10 9:56, day-47 7:43, day-49 6:57). Parameter `liquidity_sources`.
  - Equal highs/lows are not in the Boot Camp. They are ICT. Kept as a source with the API's 0.05% tolerance.
  - How long a level stays valid. Default: until first traded through.

### 1.5 Fair value gap (FVG)

- **TJR:** three candles; bullish from candle 1's high to candle 3's low; bearish from candle 1's low to candle 3's high; overlapping wicks mean no gap. (day-16 5:17, 6:41, 10:16)
- **Testable:** bullish FVG at `i` if `c[i+1].low > c[i-1].high`; zone `[c[i-1].high, c[i+1].low]`. Known at close of `c[i+1]`. Matches kumo.
- **Use:** retracement entries in the trend direction only, never reversals (day-16 3:22). No entry on touch alone; wait for a reaction (day-16 8:02).
- **Ambiguities:**
  - Later wicks shrink the gap; only the unfilled part counts (day-18 12:48).
  - Dead once price closes through the far edge (day-18 9:43, "pushes past").
  - Minimum size not given. Default 0.

### 1.6 Order block (OB)

- **TJR:** the whole leg that ran into the swept liquidity, just before the BOS. One per trend. (day-20 2:48, 7:53; day-22 7:03; day-24 7:16)
- **Testable:** for a bullish BOS at `j` after a sweep of low `L` at `k`, the OB is the run of consecutive down candles ending at or just before the sweep candle `k`. Zone: `[min low, max high]` of that run.
- **Ambiguities:**
  - Zone size. He boxes the extreme candle from the wick to the start of its body (day-24 10:18) but tells beginners to box the whole leg (day-24 25:40). Parameter `ob_zone`: `leg` (default), `wick_to_body`.
  - Wick-only touch counts as entering the OB (day-32 15:11).
- **kumo today:** last opposing *single* candle, full range, no sweep required. Needs the leg and the sweep link.

### 1.7 Equilibrium

- **TJR:** 50% of the current swing range. Uptrend: from the swing low to the swing high, below 50% is discount. Downtrend: high to low, above 50% is premium. If price makes a new extreme first, re-measure. (day-26 6:32; day-28 1:21, 6:40, 18:25)
- **Testable:** after a bullish BOS, `eq = (swing_low + swing_high) / 2` where `swing_low` is the sweep low and `swing_high` the highest high since. Long zones count as in discount if they sit below `eq`.
- **kumo today:** no detector.

## 2. Daily bias

- **TJR:** the daily market structure sets the bias; trade only in its direction. The weekly is context: a daily break against it is probably a weekly retracement. Ideally the 4h agrees. (day-34 2:06, 3:03; day-35 2:55; day-36 0:33)
- **Testable:** `bias = direction of the last daily BOS (1.3) as of the previous daily close`. No bias, no trade.
- **Ambiguities:** whether the 4h must agree. Parameter `require_4h_alignment`, default off (he trades with the daily even when the 4h disagrees, day-34 4:48).

## 3. Session and timeframes

- **TJR:** trades the NYSE open, takes a trade in the first 1.5 hours or none. No pre-market trades. Asia is a bad session to trade. (day-29 10:28, 10:45; day-18 3:15)
- **Testable:** entries only with signal candles closing in `[09:30, 11:00)` New York time.
- **Timeframes:** daily for bias, 4h/1h for zones, 15m for sweep + BOS, 5m for entry. S&P entries on 5m and 1m (day-35 11:39). v1 default: bias 1D, setup 15m, entry 5m. 1m data only goes back 30 days.
- **News:** he skips high-impact news days (CPI, NFP, FOMC, PPI) (day-29 11:33). kumo has no news calendar. v1: not filtered, and results say so. A news filter is planned (#44).

## 4. Entry models

All need, in the bias direction, inside the session window: a sweep (1.4) against the bias, then a BOS (1.3) with the bias. (day-30 3:08)

| Model | Entry | Risk (TJR) |
|---|---|---|
| `bos` | next bar's open after the BOS candle | most risky (day-30 6:03) |
| `ob` | first touch of the OB after the BOS | middle (day-30 3:53) |
| `fvg` | first touch of an FVG left by the BOS move, plus a reaction | middle (day-30 4:44) |
| `ob_fvg_eq` | `ob` or `fvg`, and the zone is in discount/premium | safest (day-30 5:31) |

- Fills are at the next bar's open (SCOPE), so a "touch" entry fills one bar later.
- **Ambiguities:**
  - The "reaction" for FVGs: a lower-timeframe BOS or just a candle closing in the bias direction (day-16 8:02). Default: a candle on the entry timeframe that closes in the bias direction inside the zone.
  - How long to wait for the pullback. Default: until the session window ends.
  - Default model `ob_fvg_eq`: the one he gives beginners.

## 5. Stop loss

- **TJR:** beyond the sweep's extreme, plus a spread buffer. If that gives poor risk:reward, beyond the OB/FVG instead. The stop is the invalidation, not a fixed distance. (day-38 1:18, 4:24, 6:12, 11:08)
- **Testable:** long stop `= sweep_low - buffer`. Short mirrors it.
- **Ambiguities:** buffer size; he suggests ~0.5 points on the S&P. Default: 2 ticks.

## 6. Take profit

- **TJR:** at building blocks; first target is the nearest draw on liquidity one timeframe above the entry timeframe; at least 1:1; usually 3-4 partials, the rest to break-even. (day-37 3:46, 4:18, 6:33; day-18 3:48)
- **Testable:** target = nearest opposing swing (1.1) on the setup timeframe beyond entry. If it is under `min_rr` R away, skip the trade.
- **Ambiguities:** partials and the break-even move are personal (day-37 4:18). v1 default: one target, no partials.

## 7. Risk and frequency

- 1-3% of the account per day; one trade a day, two at most. (day-13 3:40, 10:50; day-29 8:13)
- Testable: `max_trades_per_day = 1`; risk per trade is the app's backtest setting.

## Parameters

| Name | Default | Source / why |
|---|---|---|
| `swing_rule` | `two_candle` | day-06 2:20 |
| `liquidity_sources` | swings, asia, london | day-10 9:56, day-12 3:58 |
| `equal_tolerance_pct` | 0.05 | ICT, not TJR; matches the API |
| `fvg_min_size` | 0 | not given |
| `ob_zone` | `leg` | day-24 25:40 |
| `require_4h_alignment` | false | day-34 4:48 |
| `session_window` | 09:30-11:00 | day-29 11:01 |
| `timeframes` | 1D / 15m / 5m | day-35 7:16, 11:39 |
| `entry_model` | `ob_fvg_eq` | day-30 5:31 |
| `stop_buffer_ticks` | 2 | day-38 6:12 |
| `min_rr` | 1.0 | day-37 6:33 |
| `partials` | off | day-37 4:18 |
| `max_trades_per_day` | 1 | day-29 8:13 |

## Detector defaults vs the material

| Detector default | Verdict |
|---|---|
| Killzones Asia 20-00, London 02-05, NY 07-10 | ICT, not TJR. TJR trades 09:30-11:00 and never names Asia/London hours. Keep Asia and London as liquidity ranges; the entry window needs minute precision. |
| Swing strength 2 (fractal) | TJR uses a two-candle colour pattern. Add it as an option. |
| Order block = last opposing candle, full range | TJR uses the whole leg into the sweep. Add `leg` and `wick_to_body`, link to the sweep. |
| CHoCH swing = latest confirmed swing | Matches "most recent high/low". TJR's "BOS" is kumo's `choch`. No change. |
| Equal-high tolerance | Not in the Boot Camp. Keep 0.05% as an ICT extra. Sweeps also need plain swing levels. |
| FVG | Matches. Missing partial fills and invalidation. |
| Equilibrium | Missing. |

## Decisions (2026-11-29)

1. Swing rule: TJR's two-candle rule, fractal as an option.
2. Entry model: `ob_fvg_eq`.
3. Timeframes: 1D bias, 15m setup, 5m entry.
4. Targets: one target at the nearest opposing swing, at least 1R, no partials in v1.
5. News days: no filter in v1, flagged in results; filter later (#44).

## Not covered

- Days 39 and 42-49 were skimmed for session and stop rules only; they are practice and recaps. The playlist runs to day 55; 50-55 have no transcript yet.
- Discord-only and paid material is out of scope.
