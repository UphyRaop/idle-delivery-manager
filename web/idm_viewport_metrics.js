/* Shared CSS-pixel viewport and optional on-device layout diagnostics. */
(function (root) {
  "use strict";
  root.IDM_BUILD_SHA = "__IDM_BUILD_SHA__";

  function rect(element) {
    if (!element || typeof element.getBoundingClientRect !== "function") return null;
    const value = element.getBoundingClientRect();
    return { x: value.x, y: value.y, width: value.width, height: value.height,
      right: value.right, bottom: value.bottom };
  }

  function safeInsets() {
    const style = getComputedStyle(document.documentElement);
    const read = (side) => {
      const value = Number.parseFloat(style.getPropertyValue(`--idm-safe-${side}`));
      return Number.isFinite(value) ? value : 0;
    };
    return { top: read("top"), right: read("right"), bottom: read("bottom"), left: read("left") };
  }

  root.IDMViewportMetrics = function () {
    const viewport = root.visualViewport;
    return {
      buildSha: root.IDM_BUILD_SHA || "unknown",
      displayMode: root.matchMedia("(display-mode: standalone)").matches || root.navigator.standalone ? "standalone" : "browser",
      devicePixelRatio: root.devicePixelRatio || 1,
      innerWidth: root.innerWidth,
      innerHeight: root.innerHeight,
      documentClientWidth: document.documentElement.clientWidth,
      documentClientHeight: document.documentElement.clientHeight,
      visualViewport: viewport ? { width: viewport.width, height: viewport.height, offsetLeft: viewport.offsetLeft,
        offsetTop: viewport.offsetTop, pageLeft: viewport.pageLeft, pageTop: viewport.pageTop, scale: viewport.scale } : null,
      safeAreaCss: safeInsets(),
      canvasRect: rect(document.getElementById("canvas")),
      godot: root.IDMGameLayoutMetrics || null,
      mapLibreRect: rect(document.getElementById("idm-map-root")),
    };
  };

  function installDiagnostics() {
    if (new URLSearchParams(root.location.search).get("idm-diagnostics") !== "1") return;
    const panel = document.createElement("details");
    panel.id = "idm-layout-diagnostics";
    const summary = document.createElement("summary");
    summary.textContent = "Layout diagnostics · " + (root.IDM_BUILD_SHA || "unknown").slice(0, 8);
    const pre = document.createElement("pre");
    panel.append(summary, pre);
    document.body.appendChild(panel);
    const update = function () {
      const data = root.IDMViewportMetrics();
      pre.textContent = JSON.stringify(data, null, 2);
    };
    update();
    root.addEventListener("resize", update, { passive: true });
    root.addEventListener("orientationchange", update, { passive: true });
    root.addEventListener("pageshow", update, { passive: true });
    if (root.visualViewport) root.visualViewport.addEventListener("resize", update, { passive: true });
    root.setInterval(update, 750);
  }

  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", installDiagnostics, { once: true });
  else installDiagnostics();
})(window);
