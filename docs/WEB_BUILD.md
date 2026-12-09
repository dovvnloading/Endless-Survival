# Endless Survival — Browser expedition

**Current branch contract: 2026-12-08.** The default game is continuous real-time exploration. Earlier browser evidence in [WEB_VALIDATION](WEB_VALIDATION.md) belongs to the historical turn-based build; it does not certify this new runtime. The public Pages URL serves the explicitly published, accepted revision of `main`; a branch build or merge does not replace the published game.

## Controls and clock

Choose **Enter the Basin** on the launch screen. In the game, use **WASD / arrows** to walk, **Shift** to sprint, **right drag** to orbit and the **wheel** to zoom. Approach a site and press **E** to interact or **B** for its work list. **1 / 2 / 3** drink, eat or dress a wound. Drinking and eating continue while walking, with sprint limited to walking speed until consumption finishes. Movement cancels stationary site work and wound treatment; **X** cancels any active work. Time continues during movement, idling and work; there is no Enter-to-commit step.

**M** opens the field map, **J** the journal and **H** the guide. These reading menus stop time. **Escape** closes site work, pauses, or resumes; closing the live site-work list does not pause the world. Focus leaving the game canvas, a hidden tab or an excessive frame gap requests an explicit pause and clears movement. Resume starts without accumulated unattended time. Native input tests cover the shared policy; actual browser lifecycle acceptance remains a separate gate.

The browser startup boundary holds simulation and input until the page has revealed a visible, focused game canvas. Focus observation runs before fixed-step delivery. The page retains a read-only count of focus-loss events so a blur and refocus between frames is still observable; the five persistence/help requests remain unchanged. A resumed or restored scene discards the first frame interval, which may have begun before that transition. Returning focus by itself does not resume play.

**F5 / F9** and **Ctrl/Cmd+R** retain their browser behavior. Use the page **Save / Load / Export / Import** controls for persistence. They appear with the standard pause menu; **Shift + Tab** also opens and focuses the session controls from the canvas. Click the game or press **Escape** from a page control to return keyboard focus, then resume explicitly. The page also offers fullscreen and a field-guide request. Mobile/touch controls are not implemented.

The pause menu includes **Quality**, **Balanced**, **Performance** and **Minimum — sun shadows off** graphics; **G** opens it from play and cycles the presets while paused. Balanced and Performance lower 3D resolution, edge smoothing and shadow-map resolution while keeping the interface at full resolution. Minimum renders 3D at 25% of the viewport's width and height, with no antialiasing or sun shadows. Choosing any other preset restores sun shadows. These session settings leave geometry, collision, simulation time and long-frame pauses unchanged; a fresh browser session starts in Quality. See the [preset source](../src/presentation/graphics_quality.gd) and [current release verification](REALTIME_RELEASE_VALIDATION.md) for the observed software-renderer limits.

## Saved expeditions

The current source is the expanded Basin Circuit: five districts, 20 destinations and 24 routes. Its full geographic and persistence contract is in [BASIN_EXPANSION](BASIN_EXPANSION.md). The launch image remains a correctly labeled native capture from reviewed PR #1 until a newer inspected cover is promoted; it is not browser-frame evidence.

**Save** writes the current expedition, including active work and all fieldwork, as schema 4 to the browser-local slot `user://rill-expedition.json`. **Load** validates and restores that slot. Valid schema-3 expeditions migrate through the frozen original geography and digest rules before new fieldwork is added; existing time, position, resources and started work are preserved. Reloading the page begins a fresh expedition until Load is chosen; it does not erase the saved slot. There is no offline progression.

**Export** downloads `endless-survival-expedition.json`. **Import** selects a portable file, validates its size, schema, content identity, complete state and integrity, then replaces the live expedition in one operation. Rejected input leaves live state unchanged. A successful import does not overwrite the saved slot until Save is selected. Historical turn-based watches are rejected explicitly; their format describes different time and movement semantics.

The picker rejects files above 256 KiB before reading them, and the decoder has its own byte cap. Browser storage may be unavailable or cleared. A portable export is a separate copy; confirm its download before relying on it. Native and web use the same decoder, but cross-platform replay and actual browser picker/download behavior require explicit acceptance.

## Build and serve

```bash
python3 tools/bootstrap.py
python3 tools/validate.py
python3 tools/export_web.py
python3 -m http.server 8000 --directory build/web
```

Open `http://localhost:8000/`. The game needs HTTP serving, WebAssembly and WebGL 2. The pinned exporter uses **Godot 4.5.1 Standard**, the single-threaded Compatibility template, no native extensions and no service worker. It does not require cross-origin-isolation headers. The launch page reports missing capabilities and load failures.

First acquisition verifies the pinned official release manifest and full upstream export-template archive, extracts the two single-threaded web templates, verifies their hashes, then removes the large archive. The initial upstream archive is approximately 1.36 GB; retained templates total approximately 19.4 MB. Subsequent builds recheck their compact hashes. Caches, profiles and generated output are ignored by Git.

The exporter stages the full page, validates WASM/PCK signatures, compares runtime files with the verified template, checks relative asset references and records exact hashes/sizes before replacing `build/web`. An unsuccessful export preserves previous output. `reports/local/web-build.json` is structural evidence, not browser-play acceptance.

## Boundaries

| Source | Responsibility |
| --- | --- |
| `web/shell.html`, `site.css`, `site.js` | Loading/error UI, canvas sizing, accessible page tools and portable-file controls. |
| `src/presentation/web_bridge.gd` | Web-only adapter with five allowlisted requests and a read-only summary. |
| `src/expedition_main.gd` | Requests, explicit focus/hidden-tab pause, restore projection and summary publication. |
| `src/persistence/expedition_store.gd` | Whole-state validation, schema-4 integrity, explicit schema-3 migration and atomic replacement. |
| `src/simulation/` | Authoritative time, travel, work, survival and seeded weather. |
| `tools/export_web.py`, `export_presets.cfg` | Reproducible static build and pinned templates. |

The page can request only save, load, export, import and help. It cannot issue arbitrary simulation commands. The summary reports current time, exploration/pause mode, position, weather, selected graphics preset, the actual sun-shadow setting and selected condition/storage values for accessibility and inspection. Graphics selection uses ordinary in-game input; it adds no page command. Bridge activation waits for the first rendered frame. Native builds do not activate JavaScript.

The canvas fills the browser viewport, with backing-pixel density capped at 1.5. The session toolbar and footer overlay the standard pause menu; they reserve no permanent space during play and stay hidden in the map, journal and guide unless opened explicitly with **Shift + Tab**. This is a presentation policy, not a performance claim. The launch artwork uses the earlier [real-time expedition opening](media/expedition-opening.png), copied unchanged from `docs/media/expedition-opening.png` to the exported `cover.png`. Its [native capture manifest](../reports/expedition-render.json) records that scene, renderer and image hash. Browser rendering and interaction retain their separate acceptance gate.

## Distribution and acceptance

`.github/workflows/pages.yml` validates and exports pull requests and pushes to `main`, preserving their artifacts. Integration never publishes automatically. After exercising the exact candidate in a supported browser and recording the acceptance results, run the workflow manually on `main` with `publish=true` and `accepted_revision` set to that full commit SHA. Both artifact upload and deployment require that SHA to equal the workflow's checked-out revision. A blank or stale acceptance revision does not deploy. Runtime paths are relative to support `/Endless-Survival/`. Actions are pinned to immutable revisions, and deployment permissions are separate from read-only build permissions.

For this expedition, an actual browser review must cover walking and sprinting, camera control, work cancellation/completion, map/journal pause, resize/fullscreen, midtask save/reload/load, portable-file round-trip and invalid-import preservation. The focus sequence must include zero ticks before the first revealed/focused canvas; a quick canvas-to-toolbar-to-canvas interaction; browser-window blur/refocus between rendered frames; a hidden-tab return; preservation of an already open map/guide; and an explicit resume whose first frame spans 750 ms without charging that interval or immediately pausing again. Source and headless transition checks support these obligations but do not complete browser execution. Record browser, viewport, revision and console errors. The [current release verification](REALTIME_RELEASE_VALIDATION.md) separates completed checks, public delivery and blocked or pending interaction evidence; [earlier expedition validation](EXPEDITION_VALIDATION.md) retains its original revision and scope.

Production art, target-GPU performance, human balance/playtesting, audio listening, accessibility and broader browser/OS coverage remain separate acceptance work.

## Automated browser interaction

After full validation and export, an optional pinned Playwright runner exercises the actual WebGL game through ordinary keyboard/mouse input, the existing toolbar and real portable files:

```bash
python3 -m pip install playwright==1.62.0
python3 -m playwright install --with-deps chromium
python3 tools/test_expedition_browser.py
```

The runner defaults to the normal Quality preset. `--quality minimum` selects the public Minimum fallback through paused G input, including after a reload. Software-WebGL CI requests that option explicitly and records it in the report. The existing `--quality performance` option remains available, but the recorded Performance runs include both a complete functional pass and a slower runner's long-frame failure. Every result belongs to its actual revision, renderer and tier. Default Quality native captures remain separate from browser behavior and hardware performance acceptance.

The harness starts an isolated local HTTP server/profile and records browser/device/build hashes, screenshots, console errors and complete exported states under `reports/local/atlas-browser`. It checks walking, manual/map pause, toolbar focus loss, a real 750 ms main-thread stall, portable round-trip, browser-local mid-drink restoration after page reload, one-time supply consumption and invalid-import preservation. It adds no mutable gameplay testing API. A supplied `--chromium /path/to/browser` overrides the matched Playwright executable.

CI runs this after export and retains its evidence. A green automated software-WebGL session does not certify a human session, target-GPU frame budget, real hidden-tab throttling, OS window-focus events, all browsers or all controls. Local environments without an actual browser executable must record that limit instead of substituting structural export success. Consult [current release verification](REALTIME_RELEASE_VALIDATION.md) for current outcomes and [BASIN_EXPANSION_VALIDATION](BASIN_EXPANSION_VALIDATION.md) for the earlier expansion's evidence and scope.

## Primary platform references

- [Godot 4.5: exporting for the Web](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_web.html)
- [Godot 4.5: custom HTML shell](https://docs.godotengine.org/en/4.5/tutorials/platform/web/customizing_html5_shell.html)
- [Godot 4.5: JavaScriptBridge](https://docs.godotengine.org/en/4.5/tutorials/platform/web/javascript_bridge.html)
- [Godot 4.5.1: browser and canvas event adapters](https://github.com/godotengine/godot/blob/4.5.1-stable/platform/web/js/libs/library_godot_display.js)
- [Godot 4.5.1: Web display notification mapping](https://github.com/godotengine/godot/blob/4.5.1-stable/platform/web/display_server_web.cpp)
- [GitHub: custom Pages workflows](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages)
