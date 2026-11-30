from pathlib import Path
import json
import re
import sys

root = Path(sys.argv[1] if len(sys.argv) > 1 else "build/web")
html = (root / "index.html").read_text()
match = re.search(r'<meta name="idm-build-sha" content="([^"]+)"', html)
assert match, "exported HTML exposes the actual build SHA"
sha = match.group(1)
config_match = re.search(r"const GODOT_CONFIG = (\{[^;]+\});", html)
assert config_match, "Godot config is available for consistency checks"
config = json.loads(config_match.group(1))
asset_base = "index-" + sha[:12]
assert config["executable"] == asset_base, "engine requests SHA-versioned WebAssembly/PCK files"
for extension in ["wasm", "pck"]:
    filename = f"{asset_base}.{extension}"
    assert (root / filename).is_file() and (root / filename).stat().st_size > 0, f"versioned {extension} is present"
    assert filename in config["fileSizes"], f"Godot fileSizes uses the versioned {extension} name"
    assert f"index.{extension}" not in config["fileSizes"], f"unversioned {extension} cannot remain as a stale-cache target"
for suffix in ["audio.worklet.js", "audio.position.worklet.js"]:
    filename = f"{asset_base}.{suffix}"
    assert (root / filename).is_file() and (root / filename).stat().st_size > 0, f"versioned {suffix} is present"
    assert not (root / f"index.{suffix}").exists(), f"unversioned {suffix} cannot remain as a stale-cache target"
assert f"index.js?v={sha}" in html, "Godot loader JavaScript is revision cache-busted"
for filename in ["maplibre_bridge.css", "maplibre_bridge.js", "map_overlay_layers.js", "idm_viewport_metrics.js"]:
    assert f"{filename}?v={sha}" in html, f"{filename} is cache-busted"
assert json.loads((root / "build-info.json").read_text())["buildSha"] == sha
assert f'IDM_BUILD_SHA = "{sha}"' in (root / "idm_viewport_metrics.js").read_text()
assert re.search(r"#idm-layout-diagnostics\s*\{[^}]*bottom:\s*calc\(52px \+ var\(--idm-safe-bottom, env\(safe-area-inset-bottom", html, re.S), "optional diagnostics sit above the bottom navigation and safe area"
print("BUILD IDENTITY: 20 assertions passed")
