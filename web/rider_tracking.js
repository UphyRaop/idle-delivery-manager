/* Pure route-progress and camera-response helpers shared by the MapLibre
 * bridge and deterministic regression tests. */
(function (root) {
  "use strict";

  function clamp(value, low, high) { return Math.max(low, Math.min(high, value)); }

  function validRoute(route) {
    return Boolean(route && Array.isArray(route.coordinates) && route.coordinates.length >= 2 &&
      Array.isArray(route.segmentTimes) && route.segmentTimes.length === route.coordinates.length - 1 &&
      route.segmentTimes.every(function (seconds) { return Number.isFinite(seconds) && seconds > 0; }));
  }

  function sampleRoute(route, seconds) {
    if (!validRoute(route)) return null;
    let remaining = clamp(Number(seconds) || 0, 0, route.segmentTimes.reduce(function (sum, item) { return sum + item; }, 0));
    for (let index = 0; index < route.segmentTimes.length; index += 1) {
      const duration = route.segmentTimes[index];
      const a = route.coordinates[index];
      const b = route.coordinates[index + 1];
      const fraction = clamp(remaining / duration, 0, 1);
      if (remaining <= duration || index === route.segmentTimes.length - 1) {
        // MapLibre draws straight segments in Web Mercator. Interpolate in the
        // same projected coordinate space so the icon follows every road edge.
        const x = Number(a[0]) + (Number(b[0]) - Number(a[0])) * fraction;
        const ay = mercatorY(Number(a[1]));
        const by = mercatorY(Number(b[1]));
        return [x, inverseMercatorY(ay + (by - ay) * fraction)];
      }
      remaining -= duration;
    }
    return route.coordinates[route.coordinates.length - 1].slice(0, 2);
  }

  function mercatorY(latitude) {
    const lat = clamp(latitude, -85.051129, 85.051129) * Math.PI / 180;
    return (1 - Math.log(Math.tan(lat) + 1 / Math.cos(lat)) / Math.PI) / 2;
  }

  function inverseMercatorY(y) {
    return Math.atan(Math.sinh(Math.PI * (1 - 2 * y))) * 180 / Math.PI;
  }

  function makeBuffer(previous, current) {
    if (!previous || !current || previous.phase !== current.phase ||
        !Number.isFinite(previous.progress) || !Number.isFinite(current.progress) ||
        !Number.isFinite(previous.receivedAt) || !Number.isFinite(current.receivedAt)) return null;
    const duration = current.receivedAt - previous.receivedAt;
    if (duration < 4 || duration > 250 || current.progress < previous.progress ||
        current.progress === previous.progress) return null;
    return { from: previous.progress, to: current.progress, receivedAt: current.receivedAt, duration: duration, phase: current.phase };
  }

  function bufferProgress(buffer, now, forceCurrent) {
    if (!buffer) return null;
    const alpha = forceCurrent ? 1 : clamp((now - buffer.receivedAt) / buffer.duration, 0, 1);
    return { progress: buffer.from + (buffer.to - buffer.from) * alpha, alpha: alpha };
  }

  function cameraBlend(errorPixels, elapsedSeconds) {
    const error = Math.max(0, Number(errorPixels) || 0);
    const dt = clamp(Number(elapsedSeconds) || 0, 0, 0.1);
    if (error < 0.5 || dt <= 0) return 0;
    const normal = 1 - Math.exp(-(7 + Math.min(error, 700) * 0.035) * dt);
    const boundedLag = error > 36 ? 1 - 36 / error : 0;
    return clamp(Math.max(normal, boundedLag), 0, 1);
  }

  root.IDMRiderTracking = {
    validRoute: validRoute,
    sampleRoute: sampleRoute,
    makeBuffer: makeBuffer,
    bufferProgress: bufferProgress,
    cameraBlend: cameraBlend,
    maxCameraLagPixels: 36,
  };
})(typeof window !== "undefined" ? window : globalThis);
