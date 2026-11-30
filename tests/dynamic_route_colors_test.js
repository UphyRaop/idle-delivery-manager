const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const bridgeSource = fs.readFileSync("web/maplibre_bridge.js", "utf8");

const context = { window: {}, document: { readyState: "loading", addEventListener() {} } };
vm.runInNewContext(fs.readFileSync("web/map_overlay_layers.js", "utf8"), context);
vm.runInNewContext(fs.readFileSync("web/maplibre_bridge.js", "utf8"), context);
const icons = context.window.IDMMapIcons;
const bridge = context.window.IDMMap;
let assertions = 0;
function check(value, message) { assert.ok(value, message); assertions += 1; }
function equal(actual, expected, message) { assert.equal(actual, expected, message); assertions += 1; }

const roadA = [[101.70, 3.10], [101.705, 3.105], [101.71, 3.11]];
const roadB = [[101.71, 3.11], [101.715, 3.115], [101.72, 3.12]];
const colors = { rider_active: "#22C55E", driver_car: "#3B82F6", express_truck: "#EC4899" };
for (const [partnerKind, color] of Object.entries(colors)) {
  equal(icons.colorForKind(partnerKind), color, `${partnerKind} route color comes from its marker registry entry`);
}
check(/"line-width": 3/.test(bridgeSource), "colored route remains 3 CSS px at every zoom level");
check(/"line-width": 5/.test(bridgeSource), "route has a subtle 5px dark casing");
check(/"line-cap": "round",\s*"line-join": "round"/.test(bridgeSource), "route strokes use rounded caps and joins");

function route(id, partnerKind, coordinates, phase = "pickup", selected = false) {
  return { id, phase, service: "parcel_logistics", partnerKind, coordinates, selected };
}
function snapshot(routes) {
  equal(bridge.setGameplayOverlays({ routes, markers: [] }), true, "route update is accepted by the shared overlay bridge");
  return JSON.parse(JSON.stringify(bridge.getGameplayOverlaySnapshot().routes));
}

// Three concurrently active services use the actual partner marker kinds,
// including two routes that intentionally share the same road geometry.
let current = snapshot([
  route("rider-1-pickup", "rider_active", roadA),
  route("rider-2-pickup", "driver_car", roadA),
  route("rider-3-pickup", "express_truck", roadB),
]);
equal(current.length, 3, "multiple active deliveries retain independent route features");
equal(current.find((item) => item.properties.route_id === "rider-1-pickup").properties.route_color, colors.rider_active, "rider route is green");
equal(current.find((item) => item.properties.route_id === "rider-2-pickup").properties.route_color, colors.driver_car, "driver route is blue");
equal(current.find((item) => item.properties.route_id === "rider-3-pickup").properties.route_color, colors.express_truck, "express route is pink");
check(JSON.stringify(current[0].coordinates) === JSON.stringify(roadA), "GeoJSON road geometry is unchanged for overlapping routes");
equal(current[0].properties.route_id, "rider-1-pickup", "overlapping route order is stable by route ID");

// Pickup-to-delivery transition and a routed geometry refresh keep the partner
// color, selection semantics, and exact road coordinates.
current = snapshot([
  route("rider-1-delivery", "rider_active", roadB, "delivery", true),
  route("rider-2-pickup", "driver_car", roadA),
]);
equal(current.find((item) => item.properties.route_id === "rider-1-delivery").properties.route_color, colors.rider_active, "route retains green across pickup-to-dropoff transition");
equal(current.find((item) => item.properties.route_id === "rider-1-delivery").properties.selected, true, "selected route state survives phase transition");
check(JSON.stringify(current.find((item) => item.properties.route_id === "rider-1-delivery").coordinates) === JSON.stringify(roadB), "updated route uses replacement road geometry verbatim");
equal(current.at(-1).properties.route_id, "rider-1-delivery", "selected route is drawn after unselected overlapping routes");

// Reassignment updates the color in the same overlay update; completion removes
// only the completed partner route. The remaining route keeps its own styling.
current = snapshot([
  route("rider-1-delivery", "driver_car", roadB, "delivery", true),
  route("rider-2-pickup", "driver_car", roadA),
]);
equal(current.find((item) => item.properties.route_id === "rider-1-delivery").properties.route_color, colors.driver_car, "partner reassignment updates route color immediately");
current = snapshot([route("rider-2-pickup", "driver_car", roadA)]);
equal(current.length, 1, "completed route is removed without affecting another active delivery");
equal(current[0].properties.route_color, colors.driver_car, "uncompleted partner route retains its own color");
current = snapshot([]);
equal(current.length, 0, "save/resume reconstruction with no active routes leaves no stale route features");
const restoredActiveRoute = route("rider-7-delivery", "driver_car", roadB, "delivery", true);
current = snapshot([restoredActiveRoute]);
equal(current[0].properties.route_color, colors.driver_car, "restored active save re-derives the partner's blue marker color");
check(JSON.stringify(current[0].coordinates) === JSON.stringify(roadB), "restored active save retains its routed road geometry");

// Missing partner kind remains backward compatible for legacy bridge callers.
current = snapshot([{ id: "legacy", phase: "delivery", service: "e_hailing", coordinates: roadA }]);
equal(current[0].properties.route_color, "#3B82F6", "legacy service-only route keeps its existing fallback color");
equal(current[0].properties.partner_kind, "", "legacy route does not invent a partner identity");

console.log(`DYNAMIC ROUTE COLORS: ${assertions} assertions passed`);
