# Witness Nine — browser edition

**Play:** https://dovvnloading.github.io/Endless-Survival/

The browser edition packages the same Godot scene, deterministic simulation and schema-2 saves as the native project. GitHub Pages serves static files. There are no game accounts, backend services or remote save uploads. Desktop keyboard and mouse are the current interaction target; a responsive launch screen does not establish touch-game support.

## Keep the first watch

Choose **Enter Witness Nine** and wait for the loading bar and first rendered frame. Select **Sounding** in the game to plan a crossing to the mast. Inspect the duration, then press **Enter**. Select it again to read the tables. The pressure forecast gives you a basis for judging the exposed cargo and reed ground.

Recover the cargo's fittings and gather reed bundles. At the gauge-house, repair the roof so rain can replenish its finite cistern. Drawing water transfers stored measures into your carried supply. Harvest roots, then cook them at shelter using a reed bundle. These are finite resources and time-consuming jobs; planning them does not stop their consequences once committed.

**Prepare + rest** is available at shelter for 30 minutes, two hours or six hours. It quotes the minimum carried drinks and meal needed to finish with at least 18% water and food, then the rest itself. A drink costs two minutes; a meal costs four. The quoted total includes them. Review the supply cost and warnings, then commit once. The sequence stops on danger, preserves elapsed consequences and never spends items for steps that did not begin. It does not draw from the tank, harvest, cook, dress wounds or repeat itself.

| Control | Effect |
| --- | --- |
| Left click ground / landmark | Inspect or plan; no time passes. |
| Enter / Commit | Resolve the reviewed intent. |
| 1–4 | Select shelter, sounding mast, cargo or reeds. |
| Middle / right drag | Pan the camera. |
| Q / E; mouse wheel | Orbit; zoom. |
| F / Home | Follow the surveyor / reset the view. |
| Space | Plan a 15-minute wait; Enter still commits. |
| J / H | Field notes / field guide. |
| M | Toggle foundation audio. |
| N after death | Start a new watch. |
| Fullscreen in the page toolbar | Expand the game and its tools. |
| Shift + Tab from the game | Move keyboard focus to the browser watch tools; Tab navigates those buttons. |

Browser reload shortcuts retain their browser behavior. Use on-screen Save and Load in the web build. Click the game to return keyboard focus after using browser controls. The initial engine load is substantially larger than the launch page; a slow connection may need time.

## Saved watches

**Save** writes the current watch to one browser-local slot through Godot's `user://` storage. **Load** explicitly restores that slot. Starting or reloading the page begins a fresh watch and does not erase the saved one. There is no background or offline simulation.

**Export** downloads `endless-survival-watch.json`. **Import** opens a selected file, checks its entire schema, values, content identity and integrity digest, then replaces the live watch in one operation. A rejected file leaves the live watch and pending plan unchanged. A valid import clears the old plan but does not replace the saved browser slot until you choose Save. The native and web editions use the same format; cross-platform deterministic replay is a separate, unaccepted gate.

The picker rejects files above 256 KiB before reading them, and the shared decoder enforces its own byte cap. File contents stay on the player's device. Browser storage can be unavailable or cleared; portable exports are the separate path for carrying a watch between browser profiles or preserving it outside that storage. Confirm that the file is present before relying on it. The [current validation record](WEB_VALIDATION.md) distinguishes tested browser-local restoration from the still-open browser-file round-trip. A successful browser-storage capability check is not a guarantee against later eviction or data clearing.

## Reproduce a web build

From a fresh checkout with Python 3.10+:

```sh
python3 tools/bootstrap.py
python3 tools/validate.py
python3 tools/export_web.py
python3 -m http.server 8000 --directory build/web
```

Open `http://localhost:8000/`. Serve the files over HTTP; opening `index.html` through a filesystem URL is not supported. An existing exact-version engine can be passed with `--godot /absolute/path/to/godot` to each project tool.

The exporter uses **Godot 4.5.1 Standard**, the single-threaded Compatibility template, no native extensions, and no service worker. It does not need cross-origin-isolation headers. WebGL 2 and WebAssembly must be available. The launcher checks the official engine's missing-feature list and reports failures instead of leaving an empty canvas.

First acquisition verifies Godot's pinned official release manifest and the full **1.36 GB** upstream export-template archive. It extracts and verifies only the two single-threaded Web ZIPs, totaling approximately **19.4 MB**, then removes the large archive. Subsequent builds recheck both compact hashes. Templates, engine downloads, profiles and output are ignored by Git. The release build is the default; `--debug` selects the separately pinned debug template.

The exporter stages the complete page, checks the WASM header and PCK, compares the actual runtime files against the verified official template, validates generated file sizes and relative asset references, and only then replaces `build/web`. An unsuccessful export keeps the previous output. Do not rename individual Godot outputs or move `index.pck` away from its generated siblings.

`reports/local/web-build.json` records exact file hashes and sizes, the contract, official references and build result. This is structural evidence; it explicitly does not certify browser interaction or deployment.

## Source boundaries

| Source | Responsibility |
| --- | --- |
| `web/shell.html`, `site.css`, `site.js` | Launch/load/error presentation, canvas sizing, browser controls and file picker/download. |
| `src/presentation/web_bridge.gd` | Web-only adapter retaining one JS callback; allowlisted requests and read-only UI summary. |
| `src/main.gd` | Connect browser requests to the existing save/load/help operations and refresh presentation. |
| `src/persistence/save_store.gd` | Validate portable or disk text before replacing the live state. |
| `src/simulation/` | All authoritative rules, command costs, time, resources and RNG. |
| `tools/export_web.py`, `export_presets.cfg` | Pinned template acquisition and reproducible static release. |

The page exposes only save, load, export, import and help requests. Its status output mirrors the clock, turn and selected visible condition/storage values for accessibility and inspection; it cannot dispatch arbitrary simulation commands or mutate state. Startup waits for both engine startup and the bridge's first-rendered-frame readiness. Native builds never obtain a JavaScript interface.

Canvas resize policy 0 lets the page reserve space for its toolbar without covering the in-game HUD. Backing resolution follows the stage, with device pixel ratio capped at 1.5. This is a browser presentation setting, not a simulation change or a frame-rate claim. The launch image is the retained native neutral inspection capture and is labeled as such.

## GitHub Pages deployment

Repository **Settings → Pages → Source** is set to **GitHub Actions**. `.github/workflows/pages.yml` runs full validation and a release Web export, uploads the verified static directory, and deploys it from `main`. Pull requests build and preserve evidence without deploying. Actions are pinned to immutable commits; build has read-only repository contents, while the separate deployment job receives only Pages write and identity-token permissions.

The project path is `/Endless-Survival/`; runtime assets use relative URLs, with no assumption that the game is at the domain root. There is no service-worker cache to update or purge. Use the **Build and deploy browser edition** Actions run to inspect build/deployment failures; an uploaded artifact alone does not prove the public URL works.

## Acceptance boundaries

Preserve the native interaction suite and deterministic policy tests. After a browser-facing change, inspect the actual published render, plan and commit commands, exercise preparation, save/reload/load, and portable-file failure behavior. Inspect browser errors and test resize/fullscreen. Record the actual browser, viewport, deployment revision and any unresolved limitation in the validation record.

Desktop GPU performance, production art, a human first-week playtest, touch controls, broad browser coverage, audio listening and comprehensive accessibility remain separate gates. The shared simulation's success does not close them.

## Primary platform references

- [Godot 4.5: exporting for the Web](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_web.html)
- [Godot 4.5: custom HTML shell](https://docs.godotengine.org/en/4.5/tutorials/platform/web/customizing_html5_shell.html)
- [Godot 4.5: JavaScriptBridge](https://docs.godotengine.org/en/4.5/tutorials/platform/web/javascript_bridge.html)
- [GitHub: custom Pages workflows](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages)
