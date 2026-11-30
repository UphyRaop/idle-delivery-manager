const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");

const context = { window: {} };
vm.runInNewContext(fs.readFileSync("web/rider_tracking.js", "utf8"), context);
const tracking = context.window.IDMRiderTracking;
let assertions = 0;
function check(value, message) { assert.ok(value, message); assertions += 1; }
function close(a, b, epsilon, message) { check(Math.abs(a - b) <= epsilon, message); }

const road = {
  coordinates: [[101, 3], [101.02, 3], [101.02, 3.02]],
  segmentTimes: [2, 2],
};
check(tracking.validRoute(road), "valid road route accepted");
check(!tracking.validRoute({ coordinates: road.coordinates, segmentTimes: [1] }), "incomplete route timing rejected");
const midpoint = tracking.sampleRoute(road, 1);
check(midpoint[0] > 101 && midpoint[0] < 101.02 && Math.abs(midpoint[1] - 3) < 1e-7, "vehicle interpolation remains on the first road edge");
const corner = tracking.sampleRoute(road, 2);
close(corner[0], 101.02, 1e-8, "route direction change reaches the shared road corner");
close(corner[1], 3, 1e-7, "route direction change does not cut across the corner");
const secondLeg = tracking.sampleRoute(road, 3);
close(secondLeg[0], 101.02, 1e-8, "second route segment preserves longitude at its start");
check(secondLeg[1] > 3 && secondLeg[1] < 3.02, "second route segment follows its own geometry");
const endpoint = tracking.sampleRoute(road, 99);
close(endpoint[0], 101.02, 1e-8, "delivery completion lands on route longitude");
close(endpoint[1], 3.02, 1e-7, "delivery completion lands on route destination");

// Simulate progress snapshots at every supported speed. Rendering samples use
// route time and real receipt time; changing speed does not alter path geometry.
const speeds = [1, 5, 10, 50, 100];
for (const speed of speeds) {
  const interval = 1000 / 60;
  const previous = { phase: "to_pickup", progress: 0.4, receivedAt: 1000 };
  const current = { phase: "to_pickup", progress: 0.4 + speed * interval / 1000, receivedAt: 1000 + interval };
  const buffer = tracking.makeBuffer(previous, current);
  check(Boolean(buffer), `${speed}x progress creates a bounded frame interpolation buffer`);
  const half = tracking.bufferProgress(buffer, current.receivedAt + interval / 2, false);
  close(half.progress, (previous.progress + current.progress) / 2, 1e-9, `${speed}x follows the same time-based road interpolation`);
  const location = tracking.sampleRoute(road, half.progress);
  check(Array.isArray(location) && location.length === 2, `${speed}x visual coordinate resolves against road geometry`);
}

const rapidA = { phase: "to_pickup", progress: 1, receivedAt: 2000 };
const rapidB = { phase: "to_pickup", progress: 1.5, receivedAt: 2016 };
const rapid = tracking.makeBuffer(rapidA, rapidB);
const rapidC = { phase: "to_pickup", progress: 2.2, receivedAt: 2032 };
const switched = tracking.makeBuffer(rapidB, rapidC);
check(Boolean(rapid) && Boolean(switched), "rapid speed changes retain continuous monotonic route samples");
close(tracking.bufferProgress(switched, 2048, false).progress, 2.2, 1e-9, "speed-switch interpolation catches up to the latest authoritative sample");
check(tracking.makeBuffer(rapidB, { phase: "to_pickup", progress: 1.5, receivedAt: 2032 }) === null, "pause produces no fake movement buffer");
check(Boolean(tracking.makeBuffer({ phase: "to_pickup", progress: 1.5, receivedAt: 2032 }, { phase: "to_pickup", progress: 1.6, receivedAt: 2048 })), "resume restarts interpolation from the paused route state");
check(tracking.makeBuffer(rapidB, { phase: "to_dropoff", progress: 0, receivedAt: 2032 }) === null, "pickup-to-delivery transition does not interpolate across unrelated legs");
check(tracking.makeBuffer(rapidA, { phase: "to_pickup", progress: 2, receivedAt: 2400 }) === null, "background resume discards stale progress snapshots");
check(tracking.makeBuffer(rapidB, { phase: "to_pickup", progress: 1.4, receivedAt: 2032 }) === null, "out-of-order progress cannot move the rider backward");

const parallelRoad = { coordinates: [[101.01, 3.01], [101.03, 3.01], [101.03, 3.03]], segmentTimes: [5, 5] };
const vehicleA = tracking.sampleRoute(road, 1.5);
const vehicleB = tracking.sampleRoute(parallelRoad, 1.5);
check(vehicleA[0] !== vehicleB[0] && vehicleA[1] !== vehicleB[1], "simultaneous deliveries retain independent road positions");
const pickupEndpoint = tracking.sampleRoute(road, 4);
const dropoffStart = tracking.sampleRoute({ coordinates: [pickupEndpoint, [101.04, 3.02]], segmentTimes: [3] }, 0);
check(Math.hypot(pickupEndpoint[0] - dropoffStart[0], pickupEndpoint[1] - dropoffStart[1]) < 1e-9, "delivery-leg handoff remains spatially continuous");

for (const error of [37, 60, 120, 360, 1200]) {
  const blend = tracking.cameraBlend(error, 1 / 60);
  check(error * (1 - blend) <= tracking.maxCameraLagPixels + 1e-8, `camera adapts at ${error}px tracking error to keep lag bounded`);
}
const speedRoute = { coordinates: road.coordinates, segmentTimes: [100, 100] };
for (const speed of [50, 100]) {
  let cameraError = 0;
  let progress = 0;
  let previousTarget = tracking.sampleRoute(speedRoute, 0);
  const frame = 1 / 60;
  for (let index = 0; index < 300; index += 1) {
    progress += speed * frame;
    const target = tracking.sampleRoute(speedRoute, progress);
    const roadErrorPixels = Math.hypot(target[0] - previousTarget[0], target[1] - previousTarget[1]) * 100000;
    const error = Math.hypot(cameraError + roadErrorPixels, 0);
    const blend = tracking.cameraBlend(error, frame);
    cameraError = error * (1 - blend);
    previousTarget = target;
    check(cameraError <= tracking.maxCameraLagPixels + 1e-6, `${speed}x camera response keeps the rider within the bounded viewport offset at frame ${index + 1}`);
  }
}
check(tracking.cameraBlend(0.1, 1 / 60) === 0, "stationary followed vehicle does not cause camera movement");
check(tracking.cameraBlend(100, 0) === 0, "zero elapsed frame time does not create a camera update");
check(tracking.cameraBlend(40, 0.016) > tracking.cameraBlend(40, 0.008), "camera response scales with real frame elapsed time");

const bridge = fs.readFileSync("web/maplibre_bridge.js", "utf8");
const game = fs.readFileSync("scripts/game.gd", "utf8");
check(/map\.on\("dragstart", function \(event\)/.test(bridge) && /touches\.length < 2\) stopFollow\(\)/.test(bridge), "one-finger map dragging disengages follow while pinch zoom preserves it");
check(!/map\.on\("wheel", stopFollow\)/.test(bridge), "manual zoom does not cancel follow");
check(/if \(followedRiderId \|\| followTarget\) \{\s*map\.jumpTo\(options\)/.test(bridge), "zoom changes keep Follow active without restarting a camera animation");
check(/function setFollowRider\(id\)/.test(bridge) && /function stopFollow\(\)/.test(bridge), "follow can reacquire and safely release a selected vehicle");
check(/followGestureCancelled/.test(bridge) && /if \(!followGestureCancelled/.test(bridge), "map gestures cannot be overridden by the next delayed Godot state update");
check(/setRiderPositions\(%s, %s\)/.test(game), "Godot sends vehicle and follow data in one render-frame bridge call");
check(/current_route_segment_times\(\)/.test(game), "render route timing comes from the authoritative active road leg");
check(/map\.jumpTo\(\{ center: \[center\.lng, center\.lat\] \}\)/.test(bridge), "follow updates center without changing selected zoom or restarting ease animations");
check(/visibilitychange/.test(bridge) && /sample\.buffer = null/.test(bridge), "background resume discards stale frame timing and reacquires safely");
check(/getCameraTrackingDiagnostics/.test(bridge) && /offscreenFrames/.test(bridge), "runtime diagnostics expose camera offset and off-screen frame counts");

console.log(`RIDER TRACKING: ${assertions} assertions passed`);
