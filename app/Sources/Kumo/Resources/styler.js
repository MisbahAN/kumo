// Settings panel for the selected drawing. Controls come from the drawing's own
// style keys, so every tool gets the options it actually has.
const choices = {
  lineStyle: ["solid", "dashed", "dotted"],
  horzLabelsAlign: ["left", "center", "right"], vertLabelsAlign: ["top", "middle", "bottom"],
  horzTextAlign: ["left", "center", "right"], vertTextAlign: ["top", "middle", "bottom"],
  textOrientation: ["horizontal", "vertical"], riskDisplayMode: ["percents", "money"],
};
const names = { color: "Line color", transparency: "Fill transparency" };
const title = (key) =>
  names[key] ?? key.replace(/([A-Z])/g, " $1").replace(/^./, (c) => c.toUpperCase());

// Color inputs only take #rrggbb; the library also uses rgba().
function toHex(color) {
  const parts = color.match(/^rgba?\(([^)]+)\)/);
  if (!parts) return color;
  return "#" + parts[1].split(",").slice(0, 3)
    .map((n) => Number(n).toString(16).padStart(2, "0")).join("");
}

// Every option the tool has: its factory style, overridden by this drawing's.
function editableStyle(drawing) {
  const extends_ = /line|ray|channel|fib-retracement/.test(drawing.kind)
    ? { extendLeft: false, extendRight: false } : {};
  return {
    ...extends_, text: "",
    ...LightweightChartsDrawing.factoryStyleFor(drawing.kind), ...drawing.style,
  };
}

const panel = document.createElement("div");
panel.id = "styler";
panel.hidden = true;
// Keys typed here must not reach the chart, where Delete removes the drawing.
panel.addEventListener("keydown", (event) => event.stopPropagation());
document.body.append(panel);

function edit(id, change) {
  const latest = drawings.get(id);
  if (latest) drawings.update(change(latest));
}
const setStyle = (id, key, value) =>
  edit(id, (d) => ({ ...d, style: { ...d.style, [key]: value } }));

function control(value, key, apply) {
  let input;
  if (choices[key]) {
    input = document.createElement("select");
    for (const choice of choices[key]) input.add(new Option(choice, choice));
  } else {
    input = document.createElement("input");
    input.type = typeof value === "boolean" ? "checkbox"
      : typeof value === "number" ? "number"
      : /color$/i.test(key) ? "color" : "text";
  }
  if (input.type === "checkbox") input.checked = value;
  else input.value = input.type === "color" ? toHex(value) : value;
  if (input.type === "number") input.step = "any";
  input.addEventListener(input.type === "color" ? "input" : "change", () =>
    apply(input.type === "checkbox" ? input.checked
      : input.type === "number" ? Number(input.value) : input.value));
  return input;
}

function row(label, ...inputs) {
  const element = document.createElement("label");
  const name = document.createElement("span");
  name.textContent = label;
  element.append(name, ...inputs);
  panel.append(element);
}

function button(label, action) {
  const element = document.createElement("button");
  element.textContent = label;
  element.addEventListener("click", action);
  return element;
}

function showStyler(id) {
  const drawing = id && drawings.get(id);
  panel.replaceChildren();
  panel.hidden = !drawing;
  if (!drawing) return;
  const heading = document.createElement("strong");
  heading.textContent = title(drawing.kind.replaceAll("-", " "));
  panel.append(heading);
  const style = editableStyle(drawing);
  for (const [key, value] of Object.entries(style)) {
    if (["boolean", "number", "string"].includes(typeof value)) {
      row(title(key), control(value, key, (next) => setStyle(id, key, next)));
    }
  }
  // Fib and Gann levels: each can be switched, renumbered and recolored.
  for (const key of ["levels", "vLevels"]) {
    (style[key] ?? []).forEach((level, i) => {
      const set = (field) => (next) => setStyle(id, key,
        style[key].map((l, j) => (j === i ? Object.assign(l, { [field]: next }) : l)));
      row(`Level ${i + 1}`, control(level.visible, "visible", set("visible")),
        control(level.coeff, "coeff", set("coeff")), control(level.color, "color", set("color")));
    });
  }
  row("Locked", control(drawing.locked ?? false, "locked",
    (locked) => edit(id, (d) => ({ ...d, locked }))));
  const actions = document.createElement("div");
  actions.append(
    button("Delete", () => drawings.remove(id)),
    button("Done", () => { drawings.select([]); showStyler(null); }));
  panel.append(actions);
}

drawings.on("selection", (ids) => showStyler(ids[0]));
drawings.on("remove", () => showStyler(drawings.selection()[0]));
