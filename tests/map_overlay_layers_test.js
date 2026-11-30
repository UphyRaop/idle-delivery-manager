const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");

const context = { window: {} };
vm.runInNewContext(fs.readFileSync("web/map_overlay_layers.js", "utf8"), context);
const layering = context.window.IDMMapLayering;
const style = [
  { id: "background", type: "background" },
  { id: "roads", type: "line" },
  { id: "game-route-casing", type: "line" },
  { id: "game-route", type: "line" },
  { id: "game-marker", type: "symbol" },
  { id: "place-labels", type: "symbol" },
  { id: "road-labels", type: "symbol" },
];
const map = {
  getStyle() { return { layers: style }; },
  getLayer(id) { return style.find((layer) => layer.id === id); },
  moveLayer(id) {
    const index = style.findIndex((layer) => layer.id === id);
    if (index >= 0) style.push(style.splice(index, 1)[0]);
  },
};

assert.equal(layering.areMarkersAboveLabels(style, "game-marker"), false);
assert.equal(layering.promote(map, ["game-marker"]), true);
assert.equal(layering.areMarkersAboveLabels(style, "game-marker"), true);
assert.equal(style.at(-1).id, "game-marker");
assert.equal(layering.gameplayOverlaysAboveBasemapLabels(style, "game-route-casing", "game-route", "game-marker"), false);
// A style can append a late label layer during reload; all gameplay overlays
// must be re-promoted in casing -> route -> marker order.
style.push({ id: "late-road-label", type: "symbol" });
assert.equal(layering.gameplayOverlaysAboveBasemapLabels(style, "game-route-casing", "game-route", "game-marker"), false);
layering.promote(map, ["game-route-casing", "game-route", "game-marker"]);
assert.equal(layering.gameplayOverlaysAboveBasemapLabels(style, "game-route-casing", "game-route", "game-marker"), true);
assert.deepEqual(style.slice(-3).map((layer) => layer.id), ["game-route-casing", "game-route", "game-marker"]);
// Repair a basemap style that adds labels after the gameplay overlay.
style.push({ id: "later-label", type: "symbol" });
assert.equal(layering.areMarkersAboveLabels(style, "game-marker"), false);
layering.promote(map, ["game-marker"]);
assert.equal(layering.areMarkersAboveLabels(style, "game-marker"), true);
assert.equal(layering.promote({}, ["game-marker"]), false);
console.log("MAP OVERLAY LAYERING: 11 assertions passed");
