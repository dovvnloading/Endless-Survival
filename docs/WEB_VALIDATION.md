# Browser and preparation pass — validation record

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

The retained local Web report identifies the preceding committed revision plus `source_worktree_dirty: true`: this evidence was captured from the reviewed working increment before its publication commit. Its exact output hashes identify the built files. Remote CI will produce clean-checkout, commit-specific evidence; do not relabel the local base revision as the source of these changes.

The build uses the single-threaded Web template, no extensions, no PWA/service worker, and relative runtime assets under `/Endless-Survival/`. The first export rejected an enabled mobile-texture variant because the project imports desktop variants. The preset was corrected to the desktop browser target and the real export rerun successfully.

## Rendered review

![Native opening with bounded preparation controls](media/m1-web-native-opening.png)

Actual **1600×1000 native Compatibility** render, opening minute 0, on **Mesa llvmpipe LLVM 19.1.7 software graphics**. The shelter work panel contains separate ordinary-rest and Prepare + rest controls. The new row fits without overlapping the conditions or field notes. Native smoke also checks the compact layout. The rainy minute-674 scene was inspected after the new sequence and exact save restoration; the repaired gutter and three-water cistern agree with the restored watch.

At the high-water benchmark, 80 sampled software frames show p50 **835.266 ms** and p95 **1,010.465 ms**, with 302 draw calls and 334,520 rendered primitives. These diagnostic timings are poor for interactive play and do not measure a target GPU or the browser. This pass makes no hardware-frame-rate claim.

Scene art retains the earlier **2/4 coherent-foundation** classification. No geometry, material or animation asset was promoted. The launch image is the retained native **neutral inspection** view and explicitly says so. The browser must be inspected independently because WebGL presentation and page sizing are distinct integration paths.

## Published-browser acceptance

**Pending at this source checkpoint.** Pages is configured for GitHub Actions, and the build/deploy workflow is committed with this increment. Before accepting the browser edition, observe a successful main deployment and exercise the actual public URL through startup, visible rendering, free planning, committed movement, preparation, browser save/reload/load, portable import rejection, keyboard focus and browser errors. Record the deployed revision and observed results here in the follow-up evidence commit.

The shell review already corrected two input issues: Shift+Tab returns focus from the canvas to the page toolbar, and an import rejected during a busy movement reports that it was not applied. Those corrections are source-level review until exercised in the browser.

## Reproduction and remaining gates

Follow [WEB_BUILD](WEB_BUILD.md) for the exact native validation, Web export and HTTP serving commands. `tools/render_smoke.py` requires a display and reports native evidence separately. Pages CI validates and exports; it cannot itself certify the live interaction listed above.

Unaccepted gates include broad browser/device coverage, mobile/touch controls, real audio listening, full accessibility/remapping, browser storage power-loss behavior, target-GPU frame timing, production character/creature craft, varied long-term survival pressures and a human first-week session. Portable files reduce dependence on browser-local storage; they do not promise server backup or universal cross-version compatibility.
