# Browser and preparation pass — validation record

> Historical turn-based checkpoint. The default expedition now uses continuous real-time movement and schema-3 saves. See [current expedition validation](EXPEDITION_VALIDATION.md) and [production plan](OPEN_WORLD_PRODUCTION_PLAN.md); results below remain evidence for their original revision only.

**Date:** 2026-12-07. **Engine:** official Godot Standard 4.5.1, `f62fdbde1`. **Content:** `sounding-basin-v2`. **Save schema:** 2. **Seed:** 81733.

This pass adds a static browser edition and a bounded preparation command. It preserves the native scene, save format, rates and resource budgets. M1 remains open: production art, target-hardware performance and engaging first-week human play remain unaccepted. The [earlier provisioning record](VALIDATION.md) remains historical evidence.

## Local gates observed

| Gate | Actual result | Evidence |
| --- | --- | --- |
| Core regression | **252 checks, zero failures.** Adds preparation quoting/equivalence/interruption spending and transactional text restore. | [Full validation](../reports/m1-web-validation.json), `tests/test_runner.gd`. |
| First-week policies | **10,497 repeated invariant observations, zero failures.** Original three scenarios preserved; two controlled comparison policies added. | [Complete report](../reports/m1-routine-week.json), [economy review](M1_ECONOMY.md). |
| Command burden | **105 manual intents → 73 prepared intents**, 32 fewer (30.5%), at identical minute 10,178. Physical state, journal, RNG and resource totals match. Both execute 63 primitive maintenance actions, 32 drinks, eight meals and 27 rests. | Paired report. Only the accepted-intent counter differs. |
| Native integration | **71 rendered checks, zero failures**, with strict diagnostic scan. The native phase completed in **175.2 seconds**. Actual preparation button, quote, resource spending, final reserves, rejected-import plan preservation and valid-import plan clearing are exercised. | [Native report](../reports/m1-web-render.json), [engine log](../reports/m1-web-render.txt), `src/main.gd` smoke procedure. |
| Resource pack | **19,298,316 bytes**, SHA256 `7c0806c4a4e03a8077ab17716bb3f624189febfb66dfeada9bec5859ba76e39e`; packed main scene launches from a source-isolated root. | Full validation report. This is not a standalone native executable acceptance. |
| Web release export | **58,731,768 bytes across 12 files**, approximately 56 MiB. Exact official engine/WASM/audio bytes verified; shell/config/PCK headers, sizes, local references and copied-source hashes pass. | [Web build report](../reports/m1-web-build.json). Browser interaction is a separate gate below. |
| Simulation CPU | 1,000/1,000 accepted commands; p50 **0.302 ms**, p95 **0.643 ms**, max **0.870 ms** on the stated AMD EPYC host. | [Benchmark report](../reports/m1-web-simulation.json). Excludes rendering, saves, startup and regional streaming. |

The retained local Web report identifies the preceding committed revision plus `source_worktree_dirty: true`: this evidence was captured from the reviewed working increment before its publication commit. Its exact output hashes identify the built files. The successful remote runs below provide separate clean-checkout, commit-specific evidence; do not relabel the local base revision as the source of these changes.

The build uses the single-threaded Web template, no extensions, no PWA/service worker, and relative runtime assets under `/Endless-Survival/`. The first export rejected an enabled mobile-texture variant because the project imports desktop variants. The preset was corrected to the desktop browser target and the real export rerun successfully.

## Rendered review

![Native opening with bounded preparation controls](media/m1-web-native-opening.png)

Actual **1600×1000 native Compatibility** render, opening minute 0, on **Mesa llvmpipe LLVM 19.1.7 software graphics**. The shelter work panel contains separate ordinary-rest and Prepare + rest controls. The new row fits without overlapping the conditions or field notes. Native smoke also checks the compact layout. The rainy minute-674 scene was inspected after the new sequence and exact save restoration; the repaired gutter and three-water cistern agree with the restored watch.

At the high-water benchmark, 80 sampled software frames show p50 **835.266 ms** and p95 **1,010.465 ms**, with 302 draw calls and 334,520 rendered primitives. These diagnostic timings are poor for interactive play and do not measure a target GPU or the browser. This pass makes no hardware-frame-rate claim.

Scene art retains the earlier **2/4 coherent-foundation** classification. No geometry, material or animation asset was promoted. The launch image is the retained native **neutral inspection** view and explicitly says so. The separate browser inspection is recorded below because WebGL presentation and page sizing are distinct integration paths.

## Published-browser acceptance

**Published and exercised:** [play Witness Nine](https://dovvnloading.github.io/Endless-Survival/). The live interaction below used revision [`b1a263f`](https://github.com/dovvnloading/Endless-Survival/commit/b1a263f36408c2dec857354af32ef00d6aa9c7b9). Both [Foundation CI](https://github.com/dovvnloading/Endless-Survival/actions/runs/47943709316) and [Pages build/deployment](https://github.com/dovvnloading/Endless-Survival/actions/runs/47943709461) completed successfully for that exact revision. The remote Web artifact contains **58,731,656 bytes**; this is distinct from the earlier local artifact above.

The agent operated normal controls in connected desktop Chrome at **1920×855**, with a separate **1280×800** layout inspection. Godot reported Compatibility / WebGL 2.0 Chromium, Emscripten 4.0.10 and no threads. Browser version, hardware GPU and frame times were not measured. The canvas preserves the game's 1600:1000 aspect within the page. See the [structured browser record](../reports/m1-web-browser.json) for observed state fields, limitations and screenshot hashes.

| Live path | Observed result |
| --- | --- |
| Start and movement | The public launcher entered the rendered scene. Selecting Sounding quoted a 14 m / two-minute crossing while time stayed at minute 0. Enter moved the surveyor to the mast at minute 2, turn 1. |
| Survey and shelter | A ten-minute survey revealed the forecast at minute 12. Returning to shelter reached minute 14, turn 3. |
| Preparation | The first six-hour preparation quoted zero water, zero meals and 360 minutes; the second quoted one water, zero meals and 362 minutes. Previews held time. Commits reached minutes 374 and 736, with one carried water spent in the second sequence. Night, rain and changing water were visible. |
| Browser save and return | Saved at minute 14, advanced through both rests, reloaded the actual page, entered a fresh minute-0 watch and pressed Load. The recorded position, turn, health, hydration, nutrition, carried water, cistern, roof and alive/busy fields exactly matched the saved checkpoint. This compares the public UI projection; full-state/RNG continuation is tested separately in the core suite. |
| Tools and layout | Entered/exited fullscreen, opened/closed the field guide, orbited and zoomed without advancing time, and inspected the compact layout. Shift+Tab from the canvas focused the page Save button. |
| Diagnostics | No captured error or warning entries in the checked live session. No frame-rate claim follows from that result. |

![Preparation preview in the published Chrome build](media/m1-web-preparation.jpg)

Actual live browser at minute 374: the next preparation requires **one water and 362 minutes**. This capture precedes the small text/loading polish below. The [launcher](media/m1-web-launch.jpg) and [1280×800 restored watch](media/m1-web-compact.jpg) are retained separately.

**Portable-file acceptance remains open.** Export displayed the expected download-request confirmation. The browser download helper did not provide a completed file suitable for a real picker round-trip, so actual Chrome export completion, file import and invalid-file rejection are not claimed. The shared text decoder and state/plan preservation did pass core and native integration tests. Likewise, a normal page reload passed; the attempted synthetic F5 press did not establish physical browser-shortcut behavior. Import rejection while busy remains source-reviewed rather than a live-browser acceptance.

A separate cloud Chrome environment lacked WebGL 2. The launcher displayed the specific graphics-capability error instead of an empty canvas; the page returned HTTP 200. That environment supplies error-path evidence only.

## Corrections from the live review

The long mast notice reached the clock panel, and the Web template lacked the commit button's return-arrow glyph. The follow-up constrains the notice to **660×64 pixels**, wraps it, and uses **COMMIT Enter**. A [focused native check](../reports/m1-web-hud-polish.json) passed **seven checks**: the full description occupies two lines, ends 18 pixels before the clock panel, the commit label fits its content area, and planning still holds minute 0. The [actual rendered correction](media/m1-web-hud-polish.png) was inspected at 1600×1000 on Compatibility / llvmpipe; this is distinct from the 71-check native integration run.

The launcher now separates byte download progress from an indeterminate **Preparing Witness Nine…** phase when the pinned engine announces startup. Late byte callbacks cannot replace that phase. Scene reveal still requires the engine-start and first-rendered-frame signals. Decorative arrows use inline SVG paths so they do not depend on a font glyph. The [follow-up validation](../reports/m1-web-polish-validation.json) and [58,733,275-byte release build](../reports/m1-web-polish-build.json) retain exact local evidence; the build report's dirty-worktree metadata must remain intact.

## Reproduction and remaining gates

Follow [WEB_BUILD](WEB_BUILD.md) for the exact native validation, Web export and HTTP serving commands. `tools/render_smoke.py` requires a display and reports native evidence separately. Pages CI validates and exports; it cannot itself certify the live interaction listed above.

Unaccepted gates include the portable browser-file round-trip, broad browser/device coverage, mobile/touch controls, real audio listening, full accessibility/remapping, browser storage power-loss behavior, target-GPU frame timing, production character/creature craft, varied long-term survival pressures and a human first-week session. Portable files are a separate retention path; they do not promise server backup or universal cross-version compatibility.
