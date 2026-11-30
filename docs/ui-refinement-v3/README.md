# UI Refinement V3 Browser Evidence

Screenshots were captured from the Godot Web export in Chromium at device scale factor 1.

- `menu-*.png`: startup UI at 360×640, 375×667, 390×844, 393×852, 430×932, 768×1024, 1366×768 and 1920×1080 CSS pixels.
- `map-390x844.png`, `map-393x852.png` and `map-430x932.png`: playable map with controls, live orders/riders and bottom navigation.
- `map-safe-area-430x932.png`: same map after injecting simulated 59px top and 34px bottom CSS safe insets. The diagnostics badge was separately verified to stay above navigation; actual iPhone safe areas remain unverified on physical hardware.
- `operations-430x932.png`, `finance-430x932.png` and `settings-430x932.png`: full-page tab views.
- `rotate-844x390.png`: phone landscape orientation gate.

The automated browser used Chromium with WebGL software rendering. Map tiles loaded in the local browser smoke test, while no physical iPhone/Safari or Home Screen standalone device was available.
