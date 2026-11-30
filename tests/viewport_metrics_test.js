const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");

const source = fs.readFileSync("web/idm_viewport_metrics.js", "utf8");
function makeElement(rectValue = null) {
  return {
    rect: rectValue,
    children: [],
    style: {},
    addEventListener() {},
    append(...children) { this.children.push(...children); },
    appendChild(child) { this.children.push(child); },
    getBoundingClientRect() { return this.rect; },
  };
}
const canvas = makeElement({ x: 0, y: 0, width: 430, height: 932, right: 430, bottom: 932 });
const map = makeElement({ x: 0, y: 0, width: 430, height: 932, right: 430, bottom: 932 });
const values = new Map([["--idm-safe-top", "59px"], ["--idm-safe-right", "0px"], ["--idm-safe-bottom", "34px"], ["--idm-safe-left", "0px"]]);
const root = {
  IDMGameLayoutMetrics: { cssToGodotScale: { x: 0.9, y: 0.9 } },
  devicePixelRatio: 3,
  innerWidth: 430,
  innerHeight: 932,
  navigator: { standalone: true },
  visualViewport: { width: 430, height: 932, offsetLeft: 0, offsetTop: 0, pageLeft: 0, pageTop: 0, scale: 1, addEventListener() {} },
  matchMedia: () => ({ matches: true }),
  location: { search: "" },
  addEventListener() {},
  setInterval() {},
};
const document = {
  readyState: "loading",
  documentElement: { clientWidth: 430, clientHeight: 932 },
  body: makeElement(),
  getElementById(id) { return id === "canvas" ? canvas : id === "idm-map-root" ? map : null; },
  addEventListener() {},
};
const context = { window: root, document, URLSearchParams, getComputedStyle: () => ({ getPropertyValue: (key) => values.get(key) || "" }) };
vm.runInNewContext(source, context);
const browser = root.IDMViewportMetrics();
assert.equal(browser.buildSha, "__IDM_BUILD_SHA__", "build identity is available before the exporter stamps the production SHA");
assert.equal(browser.displayMode, "standalone");
assert.equal(browser.devicePixelRatio, 3);
assert.deepEqual(JSON.parse(JSON.stringify(browser.safeAreaCss)), { top: 59, right: 0, bottom: 34, left: 0 });
assert.deepEqual(JSON.parse(JSON.stringify(browser.canvasRect)), { x: 0, y: 0, width: 430, height: 932, right: 430, bottom: 932 });
assert.equal(browser.godot.cssToGodotScale.x, 0.9);
assert.equal(document.body.children.length, 0, "diagnostic overlay is disabled without the explicit URL switch");

root.location.search = "?idm-diagnostics=1";
document.readyState = "complete";
document.createElement = () => makeElement();
let diagnosticsInterval = null;
root.setInterval = (callback) => { diagnosticsInterval = callback; };
vm.runInNewContext(source, context);
assert.equal(document.body.children.length, 1, "explicit diagnostic query creates the optional overlay");
diagnosticsInterval();
assert.match(document.body.children[0].children[1].textContent || "", /"safeAreaCss"/, "diagnostic refresh includes actual CSS safe area measurements");
console.log("VIEWPORT METRICS: 10 assertions passed");
