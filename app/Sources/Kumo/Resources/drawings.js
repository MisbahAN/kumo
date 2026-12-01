// Drawing tools: one list per symbol, handed back to the app whenever it changes.

// New filled shapes get a hairline black border.
const bordered = ["rectangle", "rotated-rectangle", "circle", "ellipse", "triangle"];
LightweightChartsDrawing.setDefaultStyleOverride((kind) =>
  bordered.includes(kind)
    ? { ...LightweightChartsDrawing.factoryStyleFor(kind), color: "#000000", width: 0.5 }
    : undefined);

const drawings = new LightweightChartsDrawing.DrawingManager(chart, series, {
  magnet: "weak",
  // Bar times are already New York wall time.
  timeInfo: () => ({ timeZone: "UTC", intraday: isIntraday }),
});
let drawingSymbol = null, pendingSave = null;

function saveNow() {
  if (pendingSave === null) return;
  clearTimeout(pendingSave);
  pendingSave = null;
  window.webkit.messageHandlers.drawings.postMessage(
    { symbol: drawingSymbol, json: drawings.exportJSON() });
}

// The app's tool rail highlights what is armed.
drawings.on("tool", (kind) => window.webkit.messageHandlers.drawings.postMessage({ tool: kind ?? "" }));

// `change` fires on every drag frame.
drawings.on("change", () => {
  clearTimeout(pendingSave);
  pendingSave = setTimeout(saveNow, 300);
});

function loadDrawings(symbol, json) {
  saveNow();
  drawingSymbol = null;
  drawings.setTool(null);
  drawings.clear();
  if (json) drawings.importJSON(json);
  // Loading is not a change worth saving.
  clearTimeout(pendingSave);
  pendingSave = null;
  drawingSymbol = symbol;
}

// The library draws text but leaves typing it to us.
drawings.on("textEdit", (drawing, point) => {
  const input = document.createElement("input");
  input.value = drawing.text ?? "";
  input.style.cssText =
    `position:fixed; left:${point.x}px; top:${point.y}px; z-index:10; font:14px -apple-system`;
  const finish = () => {
    if (!input.isConnected) return;
    const text = input.value;
    input.remove();
    const latest = drawings.get(drawing.id);
    if (latest) drawings.update({ ...latest, text });
  };
  input.addEventListener("keydown", (event) => {
    event.stopPropagation();
    if (event.key === "Enter" || event.key === "Escape") finish();
  });
  input.addEventListener("blur", finish);
  document.body.append(input);
  setTimeout(() => input.focus());
});
