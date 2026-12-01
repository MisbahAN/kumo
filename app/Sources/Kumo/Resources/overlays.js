// Turns the /overlays response into shapes to draw. Pure, so tests can run it.
// Shapes: kind box|line|vline|text, from/to in unix seconds (to null = right edge), top, bottom.
function overlayShapes(data, enabled, range = {}) {
  // An overlay belongs to the range its starting bar falls in.
  const inRange = (ts) => ts >= (range.from ?? -Infinity) && ts <= (range.to ?? Infinity);
  const up = "#089981", down = "#f23645", muted = "#787b86";
  const gapColor = "#00bcd4", blockColor = "#ff9800";
  const tone = (direction) => (direction === "up" ? up : down);
  const shapes = [];
  const on = (name) => enabled.includes(name);
  const box = (from, to, bottom, top, color, text) =>
    shapes.push({ kind: "box", from, to, top, bottom, color, text });
  const line = (from, to, price, color, text) =>
    shapes.push({ kind: "line", from, to, top: price, bottom: price, color, text });
  const mark = (from, price, color, text, above) =>
    shapes.push({ kind: "text", from, to: from, top: price, bottom: price, color, text, above });

  if (on("sessions")) {
    for (const s of data.sessions) {
      box(s.start_ts, s.end_ts, s.low, s.high, muted, s.name);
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
    for (const s of data.swings) {
      mark(s.ts, s.price, muted, "•", s.kind === "high");
    }
  }
  if (on("sweeps")) {
    for (const s of data.sweeps) mark(s.ts, s.level, "#2962ff", "sweep", s.side === "high");
  }
  if (on("equilibrium")) {
    // Each one holds until the next.
    data.equilibria.forEach((e, i) =>
      line(e.ts, data.equilibria[i + 1]?.ts ?? null, e.price, "#7e57c2", ""));
  }
  return shapes.filter((s) => inRange(s.from));
}
