// Runs recolor.js against stub stylesheets and prints the CSS it applies: node recolor-harness.mjs RECOLOR_JS SHEETS_JSON [VARS_JSON].
// SHEETS_JSON is [[selector, {property: value}], ...], or {"sheets": [...], "adopted": [...], "later": [...]} to add a
// constructed sheet and rules it gains after a page change; colours are #rrggbb, which the stub canvas parses.
// Prints the CSS recolor last applied.
// VARS_JSON maps a var() value to the #rrggbb the page would compute for it.
import { readFileSync } from "node:fs";

const [recolorPath, sheetsJson, varsJson = "{}"] = process.argv.slice(2);
const vars = JSON.parse(varsJson);
const parsedSheets = JSON.parse(sheetsJson);
const sheetsSpec = Array.isArray(parsedSheets) ? { sheets: parsedSheets, adopted: [], later: [] } : { sheets: [], adopted: [], later: [], ...parsedSheets };
const observers = [];

const canvasContext = () => {
  let fill = "#010203";
  return {
    clearRect() {},
    fillRect() {},
    get fillStyle() { return fill; },
    set fillStyle(value) { if (/^#[0-9a-f]{6}$/i.test(value)) fill = value.toLowerCase(); },
    getImageData() { return { data: [1, 3, 5].map((i) => parseInt(fill.slice(i, i + 2), 16)).concat(255) }; },
  };
};

// Like the CSSOM, a rule's index lists longhands only; a shorthand is reachable through getPropertyValue.
const shorthands = new Set(["background"]);
const rule = ([selectorText, declarations]) => {
  const names = Object.keys(declarations).filter((name) => !shorthands.has(name));
  const cssText = `${selectorText} { ${Object.entries(declarations).map(([k, v]) => `${k}: ${v};`).join(" ")} }`;
  return { selectorText, cssText, style: Object.assign(names.slice(), { getPropertyValue: (name) => declarations[name] ?? "" }) };
};

const adoptedRules = sheetsSpec.adopted.map(rule);

globalThis.document = {
  readyState: "complete",
  createElement: (tag) => (tag === "canvas" ? { getContext: canvasContext } : { style: {} }),
  body: { append() {} },
  head: {},
  styleSheets: [{ cssRules: sheetsSpec.sheets.map(rule) }],
  adoptedStyleSheets: sheetsSpec.adopted.length || sheetsSpec.later.length ? [{ cssRules: adoptedRules }] : [],
  addEventListener() {},
};
globalThis.getComputedStyle = (el) => ({ backgroundColor: vars[el.style.backgroundColor] ?? el.style.backgroundColor ?? "" });
globalThis.MutationObserver = class {
  constructor(callback) { this.callback = callback; }
  observe() { observers.push(this.callback); }
};
globalThis.addEventListener = () => {};

const palette = { base00: "#1e1e2e", base01: "#181825", base02: "#313244", base03: "#45475a", base04: "#585b70", base05: "#cdd6f4", base08: "#f38ba8", base09: "#fab387", base0A: "#f9e2af", base0B: "#a6e3a1", base0C: "#94e2d5", base0D: "#89b4fa", base0E: "#cba6f7" };
const recolor = (0, eval)(readFileSync(recolorPath, "utf8").trim().replace(/;$/, ""));
let applied = "";
recolor(palette, (css) => { applied = css; });
if (sheetsSpec.later.length) {
  adoptedRules.push(...sheetsSpec.later.map(rule));
  for (const callback of observers) callback();
}
setTimeout(() => process.stdout.write(applied + "\n"), 400);
