const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");

const bridgeSource = fs.readFileSync("web/maplibre_bridge.js", "utf8");
const context = { window: {}, document: { readyState: "loading", addEventListener() {} } };
vm.runInNewContext(fs.readFileSync("web/map_overlay_layers.js", "utf8"), context);
vm.runInNewContext(bridgeSource, context);

const api = context.window.IDMMap;
const layering = context.window.IDMMapLayering;
const check = (condition, message) => assert.ok(condition, message);

// Actual layer expressions use screen-space widths, no zoom visibility
// interval, and rounded joins/caps. These are the agreed visual dimensions.
check(/"line-width": 5/.test(bridgeSource), "route casing remains 5 CSS px");
check(/"line-width": 3/.test(bridgeSource), "route centerline remains 3 CSS px");
check(/"line-cap": "round",\s*"line-join": "round"/.test(bridgeSource), "route caps and joins remain rounded");
check(!/id:\s*GAME_ROUTE_LAYER,[\s\S]{0,160}?minzoom\s*:/.test(bridgeSource), "route layer has no minimum zoom cutoff");
check(!/id:\s*GAME_ROUTE_LAYER,[\s\S]{0,160}?maxzoom\s*:/.test(bridgeSource), "route layer has no maximum zoom cutoff");

const layers = [
  { id: "background", type: "background" },
  { id: "roads", type: "line" },
  { id: "idm-game-route-casing", type: "line" },
  { id: "idm-game-routes-line", type: "line" },
  { id: "idm-game-markers", type: "symbol" },
  { id: "road-shields", type: "symbol" },
  { id: "place-labels", type: "symbol" },
];
const map = {
  getStyle: () => ({ layers }),
  getLayer: (id) => layers.find((layer) => layer.id === id),
  moveLayer(id) {
    const index = layers.findIndex((layer) => layer.id === id);
    if (index >= 0) layers.push(layers.splice(index, 1)[0]);
  },
};

check(!layering.gameplayOverlaysAboveBasemapLabels(layers, "idm-game-route-casing", "idm-game-routes-line", "idm-game-markers"), "baseline ordering detects routes hidden under basemap labels");
layering.promote(map, ["idm-game-route-casing", "idm-game-routes-line", "idm-game-markers"]);
check(layering.gameplayOverlaysAboveBasemapLabels(layers, "idm-game-route-casing", "idm-game-routes-line", "idm-game-markers"), "routes draw above labels while gameplay markers stay above routes");
check(layers.slice(-3).map((layer) => layer.id).join(",") === "idm-game-route-casing,idm-game-routes-line,idm-game-markers", "casing, route, marker ordering preserves visible route outlines and markers");

layers.push({ id: "reloaded-road-label", type: "symbol" });
check(!layering.gameplayOverlaysAboveBasemapLabels(layers, "idm-game-route-casing", "idm-game-routes-line", "idm-game-markers"), "late style labels are detected after a basemap style reload");
layering.promote(map, ["idm-game-route-casing", "idm-game-routes-line", "idm-game-markers"]);
check(layering.gameplayOverlaysAboveBasemapLabels(layers, "idm-game-route-casing", "idm-game-routes-line", "idm-game-markers"), "style reload repair restores route visibility deterministically");

const route = {
  id: "route:active-rider-delivery",
  properties: { route_color: "#22C55E", selected: true },
  geometry: { type: "LineString", coordinates: [[101.69, 3.12], [101.70, 3.13]] },
};
api.setGameplayOverlays({ routes: [{ id: "active-rider-delivery", phase: "delivery", partnerKind: "rider_active", coordinates: route.geometry.coordinates, selected: true }], markers: [] });
const rendered = api.getGameplayOverlaySnapshot().routes;
check(rendered.length === 1 && rendered[0].properties.route_color === "#22C55E", "active road route data and partner color are preserved by the visibility fix");
check(JSON.stringify(rendered[0].coordinates) === JSON.stringify(route.geometry.coordinates), "route coordinates remain unchanged");

console.log("ROUTE VISIBILITY: 13 assertions passed");
