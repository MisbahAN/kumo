// Turns the /overlays response into shapes to draw. Pure, so tests can run it.
// Shapes: kind box|line|vline|text, from/to in unix seconds (to null = right edge), top, bottom.
// Trades from /setups: a reward box and a risk box from the entry bar to where it ended.
function setupShapes(setups, colors) {
  return setups.flatMap((s) => {
    const long = s.direction === "up";
    const ratio = Math.abs(s.target - s.entry) / Math.abs(s.entry - s.stop);
    const zone = (price, color, text) => ({
      kind: "box", from: s.entry_ts, to: s.end_ts, snap: true, color, text,
      top: Math.max(price, s.entry), bottom: Math.min(price, s.entry),
    });
    return [
      zone(s.target, colors.takeProfit, `${long ? "Long" : "Short"} TP ${ratio.toFixed(1)}R`),
      zone(s.stop, colors.stopLoss, "SL"),
    ];
  });
}

// `asOf` is the right edge of the view: scrolled back, it shows what was live at that moment.
function overlayShapes(data, enabled, range = {}, colors = {}, reveal = null, asOf = null) {
  const now = asOf ?? Infinity;
  const revealed = (ts) => reveal !== null && ts >= reveal.from && ts <= reveal.to;
  // An overlay belongs to the range its starting bar falls in.
  // The chosen history range is about the present, so it does not apply to a past view.
  const inRange = (ts) => asOf !== null
    ? ts <= asOf : ts >= (range.from ?? -Infinity) && ts <= (range.to ?? Infinity);
  const up = "#089981", down = "#f23645", muted = "#787b86";
  const gapColor = colors.gaps ?? "#00bcd4", blockColor = colors.orderBlocks ?? "#ff9800";
  const tone = (direction) => (direction === "up" ? up : down);
  const shapes = [];
  const on = (name) => enabled.includes(name);
  const box = (from, to, bottom, top, color, text, faded = false) =>
    shapes.push({ kind: "box", from, to, top, bottom, color, text, faded });
  // The newest `count` still-relevant items, plus everything in a revealed region.
  const pick = (list, key, count, isLive = () => true) => {
    const current = new Set(list.filter((x) => inRange(x[key]) && isLive(x)).slice(-count));
    return list.filter((x) => current.has(x) || revealed(x[key]));
  };
  const line = (from, to, price, color, text) =>
    shapes.push({ kind: "line", from, to, top: price, bottom: price, color, text });


  if (on("sessions")) {
    const sessionName = { asia: "Asia", london: "London", ny_open: "NY open" };
    for (const s of data.sessions.filter((s) => !on(`hide:${s.name}`))) {
      box(s.start_ts, s.end_ts, s.low, s.high, muted, sessionName[s.name] ?? s.name);
      shapes.push({ kind: "vline", from: s.start_ts, to: s.start_ts, top: s.high, bottom: s.low,
        color: "#f23645", text: "" });
    }
  }
  if (on("gaps")) {
    // Wick of the first candle to wick of the third. Used up once filled or closed through.
    const open = (g) => g.used_ts === null || g.used_ts > now;
    for (const g of pick(data.gaps, "first_ts", 5, open)) {
      box(g.first_ts, g.used_ts, g.low, g.high, gapColor, open(g) ? "FVG" : "", !open(g));
    }
  }
  if (on("orderBlocks")) {
    const fresh = (b) => b.used_ts === null || b.used_ts > now;
    for (const b of pick(data.order_blocks, "ts", 3, fresh)) {
      box(b.ts, b.used_ts, b.low, b.high, blockColor, fresh(b) ? "OB" : "", !fresh(b));
    }
  }
  if (on("structure")) {
    for (const b of pick(data.breaks, "swing_ts", 3)) {
      line(b.swing_ts, b.ts, b.level, tone(b.direction), b.kind === "bos" ? "BOS" : "CHoCH");
    }
  }
  if (on("sweeps")) {
    const levelName = { asia: "Asia", london: "London", ny_open: "NY open" };
    // Plain swing sweeps are far more common than the rest, so they are opt-in.
    const kept = data.sweeps.filter((s) => s.source !== "swing" || on("swingSweeps"));
    for (const s of pick(kept, "level_ts", 3)) {
      // From the bar that made the level to the bar that swept it.
      const what = s.source === "equal" ? `equal ${s.side}s`
        : `${levelName[s.source] ?? s.source} ${s.side}`;
      shapes.push({
        kind: "line", from: s.level_ts, to: s.ts, top: s.level, bottom: s.level,
        color: colors.sweeps ?? "#7e57c2", text: `Swept ${what}`, plain: true,
      });
    }
  }
  const last = on("equilibrium")
    ? data.equilibria.filter((e) => e.ts <= now).at(-1) : undefined;
  if (last) {
    // Only the current range. Its records share the swept extreme it is measured from.
    const anchor = last.direction === "up" ? "low" : "high";
    const start = data.equilibria.find(
      (e) => e.direction === last.direction && e[anchor] === last[anchor]).ts;
    for (const [price, text, dash] of [
      [last.low, "0%", [6, 4]], [last.price, "50%", [1.5, 3]], [last.high, "100%", [6, 4]],
    ]) {
      shapes.push({
        kind: "line", from: start, to: null, top: price, bottom: price, color: "#000", text, dash,
      });
    }
  }
  return shapes.filter((s) => inRange(s.from) || revealed(s.from));
}
