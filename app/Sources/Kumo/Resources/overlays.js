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

function overlayShapes(data, enabled, range = {}, colors = {}) {
  // An overlay belongs to the range its starting bar falls in.
  const inRange = (ts) => ts >= (range.from ?? -Infinity) && ts <= (range.to ?? Infinity);
  const up = "#089981", down = "#f23645", muted = "#787b86";
  const gapColor = colors.gaps ?? "#00bcd4", blockColor = colors.orderBlocks ?? "#ff9800";
  const tone = (direction) => (direction === "up" ? up : down);
  const shapes = [];
  const on = (name) => enabled.includes(name);
  const box = (from, to, bottom, top, color, text) =>
    shapes.push({ kind: "box", from, to, top, bottom, color, text });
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
    for (const g of data.gaps) {
      // A dead gap keeps its full size; a live one shows only what is still unfilled.
      const live = g.dead_ts === null;
      box(g.ts, g.dead_ts, live ? g.unfilled_low : g.low, live ? g.unfilled_high : g.high,
        gapColor, live ? "FVG" : "");
    }
  }
  if (on("orderBlocks")) {
    // The API gives blocks no end, so only the newest few stay readable.
    for (const b of data.order_blocks.filter((b) => inRange(b.ts)).slice(-5)) {
      box(b.ts, null, b.low, b.high, blockColor, "OB");
    }
  }
  if (on("structure")) {
    for (const b of data.breaks) {
      line(b.swing_ts, b.ts, b.level, tone(b.direction), b.kind === "bos" ? "BOS" : "CHoCH");
    }
  }
  if (on("sweeps")) {
    const levelName = { asia: "Asia", london: "London", ny_open: "NY open" };
    // Plain swing sweeps are far more common than the rest, so they are opt-in.
    for (const s of data.sweeps.filter((s) => s.source !== "swing" || on("swingSweeps"))) {
      // From the bar that made the level to the bar that swept it.
      const what = s.source === "equal" ? `equal ${s.side}s`
        : `${levelName[s.source] ?? s.source} ${s.side}`;
      shapes.push({
        kind: "line", from: s.level_ts, to: s.ts, top: s.level, bottom: s.level,
        color: colors.sweeps ?? "#7e57c2", text: `Swept ${what}`, plain: true,
      });
    }
  }
  const last = on("equilibrium") ? data.equilibria.at(-1) : undefined;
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
  return shapes.filter((s) => inRange(s.from));
}
