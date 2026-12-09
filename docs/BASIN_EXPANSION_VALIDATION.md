# Basin Circuit — validation and review record

**Date:** 2026-12-08. This record belongs to the 1,536 m Basin Circuit expansion following the merge of [PR #1](https://github.com/dovvnloading/Endless-Survival/pull/1) at `0a3931b8b5001bc4c1d32511ae1015336ee9287b`. It does not replace the earlier [expedition evidence](EXPEDITION_VALIDATION.md) or promote those images and counts to this runtime.

## Scope and execution status

The implementation passed its geography, finite-economy, persistence and scoped presentation gates. The current source expands the region to 2.359296 km², with five districts, 20 sites, 24 connections, four restorable camps and a complete survey-and-return commission. [BASIN_EXPANSION](BASIN_EXPANSION.md) specifies the behavior; the [generated plot](media/expanded-basin-plan.svg) records exact coordinates and 9,515.515 m of route polylines, counting shared approach spurs within each route.

Current reviewed runtime **`189da83aa1c997eb733d587a246a4845a3c805b1`** passed native CI with **63 input/render checks, 49 atlas-gallery checks and thirteen reviewed normal images**. Its actual exported browser passed **32 checks in public Minimum**, on clean PR merge `b6fc3c34d48057e17688614043e250ce69aa46f9`. The [current gallery](BASIN_GALLERY.md) and [CI provenance manifest](../reports/basin-minimum-ci.json) retain the actual frames, exact runs, artifact digests and unchanged report bytes. The software browser averaged **3.67 FPS** in named post-selection intervals; functional acceptance remains separate from smooth gameplay and target-hardware performance.

The earlier **`533267ad`** native Quality gallery and 30-check Performance browser pass remain in the [baseline manifest](../reports/basin-expansion-ci.json). The unchanged game's subsequent evidence-only rerun failed on a slower software renderer. That failure, the explicit Minimum fallback and the new actual results are recorded here without promoting historical evidence to a different source.

The latest combined local gate **passed** on pinned Godot 4.5.1 Standard, including the Minimum tier and shader/camera reductions. [The Minimum report](../reports/basin-expansion-minimum.json) retains the complete machine summaries, public journey, actual pack bytes/hash and 191 input hashes verified unchanged during the run. It labels the uncommitted working tree based on `ab1a55a9`, without inventing a later source SHA. The earlier [graphics-selection report](../reports/basin-expansion-graphics.json) retains its 5,053-check baseline and 64 input hashes independently matched to source `533267ad`. [The initial 998-check report](../reports/basin-expansion-local.json) remains a distinct checkpoint based on the PR #1 merge.

| Combined local gate | Passing checks / result |
| --- | ---: |
| Expedition rules and strict saves | 181 |
| Fixed-clock delivery | 12 |
| Fieldwork and authentic migration | 106 |
| Atlas routes, geometry and residency | 336 |
| Camera structural volumes | 26 |
| Terrain seam geometry | 2,920 |
| Scenery distribution and original-region compatibility | 1,115 |
| Complete public-step journey | 124 |
| Environment, exposure and geography | 132 |
| Application/UI integration | 103 |
| **Expedition total** | **5,055** |
| Retained historical simulation suite | 252 |
| Historical first-week invariant observations | 10,497 |
| Original asset integrity | 13 models, 24 textures, 80,078 model triangles |
| Exported resource pack | 19,494,904 bytes; isolated packed startup passed |

These counts have different scopes; repeated first-week observations are not 10,497 distinct scenarios. CPU test execution is accelerated and headless, so its elapsed time does not establish playable renderer frame delivery. The latest packed-resource SHA-256 is `ba41b69c6799fa6618a0ca17e57d43ca5ad176ab9afc62db214fa7bbaa2c8db1`.

After reviewing the first native gallery, the complete local gate passed again with **5,037 expedition checks**: the earlier 998, 2,920 seam checks, 1,115 scenery checks and four additional atlas-layout integration assertions. Historical regression and first-week observations still passed, as did the isolated startup of the 19,490,500-byte resource pack. [The visual-fix report](../reports/basin-expansion-visual-fixes.json) preserves this complete run, targeted geometry/distribution results, the repeated full public journey and 59 exact source/test/configuration hashes. This source is based on `6ea8cde1be2a1d1784f83b36ce2297d216df352e`; the report labels its corrected working tree and does not claim pending native or browser results.

The subsequent graphics-selection increment also passed the full local gate: **5,053 expedition checks**, with integration increasing from 85 to 101. The historical suites, full public journey and isolated exported-pack startup still passed. [Its retained report](../reports/basin-expansion-graphics.json) records the complete results and 64 exact source/test/configuration hashes, based on `ba25e31f63b48f23aaf5ecc18ed51a0d936a06b2`. Rendering presets were functionally exercised through ordinary GUI/keyboard controls; this report does not substitute for actual native/browser observations.

## Current native and Minimum browser acceptance

The [source-native workflow](https://github.com/dovvnloading/Endless-Survival/actions/runs/48185553988) and [PR foundation workflow](https://github.com/dovvnloading/Endless-Survival/actions/runs/48185562466) both passed for runtime `189da83a`. The source run passed **63 ordinary input/render checks, 49 atlas/restoration checks and 45 separate shadow checks**. Foundation artifact **16230006316**, 29,818,470 bytes, matched GitHub SHA-256 `4208159fb3271c63586f63f393fe47ba65a94e9ec71b0d8004708f174cd4bc9c`. The byte-exact [ordinary report](../reports/basin-minimum-expedition-render.json), [atlas report](../reports/basin-minimum-atlas-render.json) and thirteen normal native PNGs are retained.

All six ordinary views—opening, map, dusk, night, rain and ridge—and all seven atlas views were inspected. Recorded camera poses, player positions, minute/tick, weather and fieldwork match the earlier reference. All retain default **Quality**, scale 1.0, 4× MSAA, requested shadow atlas 4096 and full depth precision, on Godot 4.5.1 Compatibility / X11 / llvmpipe LLVM 20.1.2 at 1600 × 1000. The seam closures, scattered scenery, visible atlas selection and repaired roof/cistern projection remain coherent. No new camera, material or shader defect was observed. Logs contain only the software driver's unsupported V-Sync warning. Cosmetic shader time varies, so matching conditions and visual review do not claim byte-identical pixels.

Native awaited-frame p50/p95 were **1,404.811 / 3,725.883 ms** for this software runner and scenario. These values do not establish a GPU optimization gain or smooth play. The ordinary scenario uses accelerated fixed steps, and the distant gallery uses declared position fixtures; the separate public journey and actual browser checks retain their own scopes.

The [actual Minimum browser workflow](https://github.com/dovvnloading/Endless-Survival/actions/runs/48185562474) passed **32/32 checks in 396.073 seconds**, on clean PR merge **`b6fc3c34d48057e17688614043e250ce69aa46f9`** containing source `189da83a`. Artifact **16228773918**, 63,858,016 bytes, matched SHA-256 `2ae0f1874392cf1d9bd390e35d33fb5e5c6b2937841f37d84711081df2b9c76b`. [The original raw report](../reports/basin-browser-minimum.json) records Chromium 151.0.7922.34, ANGLE/Vulkan SwiftShader, a 1280 × 800 page, a 1280 × 724 canvas and `source_dirty: false`.

Both launches began in Quality. Three ordinary G presses selected Minimum while paused, preserving the complete exported state. Ordinary input moved the player **1,798.36 mm** with time advancing. Pause/map/focus tests preserved exact state and required explicit resume without replaying held movement. The induced 750 ms stall was observed at **766.7 ms** and correctly paused. Actual IndexedDB `/userfs` → `FILE_DATA` persisted digest `4853ffcbae234e212b9438ebddd5d1fef88afa14efa8baf888eba3df3002f809`; page reload and Load reproduced the unfinished drink exactly, which then completed through real frames without a second supply spend. Valid portable restoration, invalid-import preservation and the no-runtime-error gate passed. Deployment was skipped. The three actual browser PNGs were inspected: Minimum is visibly selected, the 3D view is intentionally coarse, and UI/atlas text retains full resolution.

[The reproducible frame analysis](../reports/basin-browser-minimum-frame-analysis.json) includes every complete sampling window within named post-selection intervals and excludes windows overlapping the deliberate stall. It never selects by frame-gap values. Its **133 windows / 532 frames / 144.8609 seconds** give **3.67249 observed FPS**, median window-p50 **266.6 ms**, maximum gap **350 ms**, and no gaps over 500 ms in those intervals. Across all 146 Minimum-labelled windows, the only gap above 500 ms overlaps the induced stall. Startup, transitions and the stall remain in the raw report. This is functional software-renderer evidence; smooth play, Quality browser acceptance and reference-hardware budgets remain open. Preset and runner differences prevent a causal shader-speedup claim.

## Complete public-step expedition

`tests/expedition_journey.gd` starts `new_game(81733)` with the ordinary two water, one ration, two dressings and no repair materials. It reaches Old Quarry, recovers finite materials, restores Haul Road Refuge, completes the Basalt circuit, then travels through Ash, Glasswash and Reed Sea before returning through the saltmarsh to file the report at the mast. It uses public movement and timed-action calls, with no position assignment, inventory grant, invulnerability, clock jump or skipped work.

The observed first run passed **124 checks, zero failures**, taking **75.78 seconds of accelerated test execution**. That execution time is not a live renderer benchmark.

| Measurement | Observed result |
| --- | ---: |
| Accepted fixed steps | 117,392 |
| Actual walked distance, summed X/Z motion | 7,623.549 m |
| Elapsed world minutes | 2,934, plus the saved subminute phase |
| Equivalent active real time at normal 20 Hz | 97.827 minutes |
| Minimum health | 1,000 / 1,000 |
| Restored waystations | 4 |
| Recovered caches | 5 |
| Recorded observations | 6, including all four required outer sites |
| Filed basin report | 1 |
| Exact encode/restore checkpoints | 8 |
| Shelter rests | 53 × 30 world minutes |
| Drinks / meals / water draws | 13 / 2 / 4 |

Each checkpoint compares the entire restored snapshot with the pre-save state. The policy fails if work is interrupted; actual interrupted-work cases are exercised separately in the focused fieldwork suite. It is one deterministic feasibility policy, not an optimal route or human playtest.

**Balance interpretation:** the survival margin is generous and sheltered recovery dominates this conservative policy's elapsed time. The test proves that distant exploration and return are possible through finite supplies; it does not show that repeating shelter rests is enjoyable, that every circuit order is equally viable, or that an uncoached player understands the provisioning plan. Human route choice, timing and maintenance burden remain explicit production work.

## Geography, residency and camera

The independent atlas suite exercises all 24 route connections in both directions at brine −150, 600 and 1,350 mm. Its 57,396 outer segments invoke the production sweep, including its smaller samples and triangle-boundary checks. It validates a dry refuge connection from the original opening, shared site/route metadata, graph connectivity, all 576 regional scenery chunks, bounded eviction/regeneration and 12 distant render-state restores.

The corrected geography passed **336 behavioral assertions** in the clean combined runtime gate. At the 12 restored outer positions, detailed/coarse terrain remained at most 25 chunks, scenery at most nine and horizon tiles at most 144; pending queues drained, ground matched the authoritative surface, coverage remained complete, cached original models did not grow and presentation did not alter the simulation. These are residency/correctness measurements, not frame-time or memory-byte certification.

The dedicated camera suite passed **26 checks** for all four refuge interiors, roof underside/top volumes, structural posts and the original sealed house. It uses each roof's actual lower and upper surfaces, preserving the clear space beneath a walk-under roof so the follow camera does not collapse into the player.

## Finite fieldwork, migration and UI

Focused tests exercise cache preview purity, finite and partial transfers, cancellation, exact completion, duplicate-work rejection, remote rain collection, full-cistern behavior, camp shelter reach, independent camp state, report prerequisites, malformed fields/quotes and unchanged live state after rejection. The full gate includes authentic schema-3 mid-drink and mid-cook envelopes generated at the PR #1 merge, preserving all earlier fields and already-spent ingredients through schema-4 continuation.

The expanded integration run passed **81 checks** before the final combined gate. Added cases exercise real paused Down-key GUI routing, filtered catalog/marker/title/tracking consistency, chart selection outside a filter, cursor-anchored zoom and limits, pan/release/clamp, marker and free waypoints, complete-state immutability while reading, and a real camp-repair button through asynchronous completion into context/objective/journal updates.

## Concrete defects corrected during review

- Initial route lines intersected camp, reserve and landmark structures. Explicit porch/side approaches now avoid their real collision footprints rather than weakening them.
- A southern connection flooded at high tide. Its raised approach was extended and swept at all three levels.
- The original shore position is not a safe maximum-tide return endpoint. The four inner routes now meet the dry Witness Nine porch while preserving their indexes, destinations, old terrain and old scatter exclusions.
- Shelter work previously admitted a 3.0–3.2 m band outside actual camp protection. Start and save validation now use the same 3.0 m radius, protected by a 3.1 m rejection case.
- Cache-job validation could normalize untrusted nested quote data too early. Item identity/type/range validation now precedes comparison with the quote built from already-validated fields.
- New landmark materials initially loaded archival PNGs under `.gdignore`, producing runtime loader errors. They now reuse embedded imported GLB materials. The earlier atlas run's 336 passing assertions did not override its failed runtime-error gate; the subsequent combined validator passed cleanly and the exported pack also launched from an isolated resource root.
- Atlas filtering could retain a hidden selected destination. Selection, visible row, marker, title and tracking now stay synchronized. Completed-site copy shows current condition and labels the immutable source description as an original chart note.
- Depleted-stock objective advice and E inspection could describe stale supplies. Both now explain current state.
- Filled camp markers passed an outline-width argument to filled drawing, causing repeated warnings; filled and outlined markers now use appropriate parameters.
- Review of the first seven native expansion frames found thin sky gaps where the 4 m terrain perimeter met the 16 m horizon. New seam geometry joins the two actual edge surfaces, handles either height ordering and crossings, and stays below 1,280 triangles. Its focused regression passed 2,920 checks, including 2,865 ray/triangle span probes from nine positions. The corrected `ba25e31` and final `533267ad` native frames were inspected; the sampled Glasswash and Reed boundary openings are closed.
- The original linear scenery hash also produced obvious diagonal prop bands in the new districts. Outer chunks now use nonlinear deterministic integer mixing; original chunks retain their exact hash and records. The focused 1,115-check suite covers 13,653 regenerated outer records, distribution across 470 populated chunks, all 1,109 retained original records, and exclusion of new prop footprints from the old save region. This protects placement and compatibility, not ecological plausibility.
- The first atlas capture selected Ashbound correctly but left its catalog row offscreen: its initial scroll request ran before the hidden list acquired a usable layout. Deferred show/resize handling now reveals the whole selected row after layout. Integration passed 85 checks, including first-open and filter transitions; the native capture now asserts and records the resolved row rectangle and scroll position.

## Native frames and browser acceptance

`tools/render_atlas.py` produces seven actual native 1,600 × 1,000 images: the complete atlas, Ashbound Refuge before/after an ordinary 1,200-tick repair, and the four outer landmarks. Distant placement is explicitly declared as a validated save fixture. Capture reports record engine, renderer/device, time, weather, position, camera, fieldwork, residency, run identifier and PNG hashes. The separate public journey establishes walking; fixture captures do not.

`tools/test_expedition_browser.py` exercises the actual exported WebGL runtime through ordinary input and the existing five-request bridge. It records exported state comparisons for pause/map/focus/stall, real downloads/imports, browser-local mid-drink save/reload/load, exact one-time spending and invalid-import preservation. It uses no arbitrary gameplay state bridge. See [WEB_BUILD](WEB_BUILD.md) for the pinned runner setup.

The local workspace has no usable Chromium payload; its system command is only a wrapper. The official matching browser download returned HTTP 403. Native X startup also cannot create its required temporary lock under the available permissions. These are local execution limits, not passing browser/native results. CI is configured to run the real native gallery and actual browser interaction in suitable environments and retain the resulting reports and frames.

The first [source-native CI run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48169442721) completed successfully at `90c8a3d89446f8c423ab7037c2eba61356b9eee5`: 63 ordinary expedition input/render checks, 48 atlas-gallery checks and seven new gallery frames on Godot 4.5.1 Compatibility, llvmpipe LLVM 20.1.2, X11, 1,600 × 1,000. The downloaded foundation artifact was verified against SHA-256 `c1158a0816960db28343d10864991e503baf47cf0faffff48319bd9da21b27c1`. All seven gallery frames were inspected. Roof restoration and its cistern connection were visible, but the seam, scatter and first-layout defects above were found despite passing assertions. Those frames remain evidence of that earlier source, not visual acceptance of the corrected implementation.

The first [browser CI run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48169448774) passed full validation, template checks and web export, then failed before launch with zero browser checks: Chromium's temporary Unix socket path was 124 bytes, beyond the platform limit. The harness now uses the ignored `build/t` directory for both browser and driver temporary files, reducing that exact CI path to 104 bytes, with an explicit preflight limit. This is a test-runner correction; the game source is unchanged.

The [second browser run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48171191645) launched actual Chromium 151.0.7922.34 with ANGLE Vulkan SwiftShader at 1,280 × 800, passed launch and exact opening-position checks, then timed out before its movement assertion. Its actual opening image says “Paused after a long frame”; the portable state contains one fixed tick and no movement. There were no page errors. The report did not preserve which of the intervening focus/resume waits timed out, so a persistent rendering bottleneck remains a hypothesis rather than a proved diagnosis. The next harness revision records named waits, bounded frame-gap observations and failure state before browser teardown. Clock, focus and long-stall safeguards remain unchanged. This run does not establish browser acceptance.

The [diagnostic browser run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48174931583), from source `ba25e31f63b48f23aaf5ecc18ed51a0d936a06b2`, resolved that uncertainty. Resume reached the published live state and ordinary S input was delivered, but the movement/time assertion failed. Between 30 and 150 seconds after navigation, all 101 recorded frames exceeded 500 ms: 1,166.6–1,233.3 ms gaps, median 1,183.4 ms. The document remained focused and visible with the canvas active. Startup also had longer gaps, but waiting for initial loading would not remove this sustained software-rendering cost. That earlier pre-preset default configuration did not pass this software-WebGL movement gate. [The original failure report](../reports/basin-browser-quality-failure.json) preserves the actual merge-tree revision, dirty-checkout flag, named assertion, zero movement, frame windows and pre-teardown observations. Its source revision was validated separately; the raw dirty flag is not relabeled as a clean checkout, and this historical failure is not an exact-source measurement of the later `533267ad` Quality preset.

The public graphics presets in [ADR-025](DECISIONS.md#adr-025-offer-explicit-rendering-tiers-without-changing-time-or-geography) address rendering cost without changing simulation or weakening the long-frame guard. The focused integration suite passed 101 checks, including byte-identical midtask saves across real GUI/keyboard preset changes. The final browser run explicitly selected Performance through the public paused G control. Default Quality remains the native gallery reference.

### Reviewed native baseline and frames

The [reviewed baseline source-native run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48176965559) passed on `533267ad5cfba1cccb1c05fd7d35d69f942e6f0b`. Its **63-check expedition scenario** and **49-check atlas gallery** both report zero failures. The separate shadow diagnostic passed its 45 checks. The foundation artifact is **16224324391**, 29,822,609 bytes, verified against GitHub SHA-256 `44fde0b7d2f9564b642d72d2f5ad14ef4c045c755963a0da84b4edb6a9f6b746`. The unchanged [expedition report](../reports/basin-expedition-render.json) and [atlas report](../reports/basin-atlas-render.json) retain the full scenarios and capture metadata.

All seven baseline atlas PNGs were reviewed. Ashbound's selected row is fully visible; the damaged roof becomes complete after the actual timed repair, its cistern drain appears, and the prompt, material spending and 1/9 objective agree. The Glasswash and Reed boundary cracks and the outer diagonal prop bands are absent in these views. All four outer landmarks load, contact the terrain and retain readable structural silhouettes. The [baseline manifest](../reports/basin-expansion-ci.json) identifies the retained `533267ad` pixels; the [current gallery](BASIN_GALLERY.md) displays the separately reviewed `189da83a` captures.

Every baseline atlas capture used **Quality**, 3D scale **1.0**, **4× MSAA**, a requested **4096** shadow atlas and full shadow depth precision, on Godot 4.5.1 Compatibility / X11 / llvmpipe LLVM 20.1.2 at **1600 × 1000**, seed 81733. These are the same public presentation settings available in play. The distant gallery uses declared position fixtures; the native expedition scenario also contains accelerated fixed-step sequences and does not certify automatic wall-clock delivery. The actual browser run below exercises that delivery separately. The native scenario's awaited-frame p50/p95 were **1,119.425 / 2,931.554 ms**, specific to this software runner and scenario, with no target-GPU inference.

The earlier [corrected native run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48174924215) at `ba25e31` also passed 63 + 49 checks with all seven images reviewed. The final source run repeats the evidence after the graphics controls were introduced; the historical run is not substituted for it. Sparse far hills, uniform materials, simple Crown forms, bright waystakes and the spire apex partly under the compass remain visible craft limits.

### Actual browser behavior in Performance

The [baseline browser run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48176978142) passed **30/30 checks in 452.034 seconds** on Chromium **151.0.7922.34**, ANGLE/Vulkan **SwiftShader**, with a 1280 × 800 page and 1280 × 724 game canvas. Its source was the clean PR merge checkout **`354416b108b21107caa492193ea656eccf8854b8`**, for candidate `533267ad`; the raw report records `source_dirty: false`. Artifact **16224843450**, 63,926,071 bytes, matched SHA-256 `218d8703b7bae3689b605eb4bef460bbf55b69e83668fa183c8508ce28fd8928`. [The complete original report](../reports/basin-browser-performance.json) is retained unchanged.

Both page launches began in Quality. The harness used two ordinary G presses while paused to select Performance, verified that the complete simulation state stayed identical, then resumed explicitly. Ordinary input moved the player **1,438.69 mm** while advancing time. Manual pause and the map preserved exact state. Moving focus to the page toolbar paused the game, cleared held input and required explicit resume. An induced 750 ms browser stall produced an observed 766.6 ms gap and the expected exact-state pause; the 500 ms safeguard was unchanged.

Portable export/import restored exact state. A drink saved at **56/80 ticks** had spent its water exactly once. The test read actual IndexedDB `/userfs` → `FILE_DATA` and verified save digest `427ec1285c69d3c399fff5bc045b82dca01fe3042344be0c9bb33432edaf0e26` before reloading the real page. Loading reproduced the full saved state and digest; subsequent real frames completed the task without spending another water. An invalid import preserved the live expedition. No JavaScript page errors or Godot runtime errors were observed. Pages deployment was skipped.

The [reproducible frame analysis](../reports/basin-browser-frame-analysis.json) selects every complete sampling window within named post-selection intervals, excluding only windows overlapping the deliberately induced stall. It never filters by measured gaps, frame counts, focus, pause state or graphics value. Its 177 windows contain 531 frames across 196.8421 seconds: **2.6976 observed FPS**, median window median gap **366.7 ms**, maximum gap **483.4 ms**, with no gaps above 500 ms in those selected intervals. Startup, preset transitions and the deliberate stall remain in the raw report outside that measurement scope. This is still very slow software rendering. It establishes the reported functional paths; it does not meet smooth-play, Quality-in-browser or target-device acceptance.

### Evidence-only rerun exposes insufficient Performance margin

The [follow-up browser run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48181110705) tested evidence-only head `ab1a55a92d184dfe92227c939a86071e4a2a8621` through clean PR merge `4fe42bac6e2f55a0d2c244017ab50ee41ae0557e`. Runtime, tests, tools, web code and workflows were byte-identical to the previously exercised source. Both push and PR foundation validators passed, but this browser run failed its first `Await published paused=false` condition after 180 seconds. It completed **eight checks in 411.062 seconds**, including public Performance selection and complete-state preservation; movement and later persistence checks were never attempted. There were no JavaScript or Godot runtime errors. Deployment was skipped.

[The unchanged raw report](../reports/basin-browser-performance-failure.json) and [failure provenance](../reports/basin-browser-performance-failure-provenance.json) preserve artifact **16228032793**, 62,410,569 bytes, SHA-256 `d4113d45167cd668f1e22ab0e0d6d10736ef311658aba6cee9d01cccd9fe4a89`. The screenshot says **“Paused after a long frame.”** The canvas was focused and visible throughout the measured post-selection interval. All **334 frames in 167 complete windows** exceeded 500 ms: median window-p50 **583.2 ms**, minimum window-p50 **566.5 ms**, maximum gap **616.7 ms**. Selection uses named timestamp bounds, never gap-based filtering.

The public resume path correctly acknowledged focus, cleared input/debt and discarded its first delivery; the next oversized frame re-paused before a sustained live state could publish. This was a throughput failure, with no evidence of lost input or focus-ordering failure. The earlier 30-check pass remains evidence for its runner, but does not establish reliable Performance delivery across software runners. [ADR-026](DECISIONS.md#adr-026-retain-the-stall-safeguard-and-provide-an-explicit-software-fallback) adds an explicit public Minimum tier and removes shader/camera work whose result is redundant. Clock, focus, geometry and the 500 ms safeguard remain unchanged. Its full local gate passed **5,055 expedition checks**, including real GUI selection and exact midtask-state/save preservation across four presets. The fresh compiled pixels and actual Minimum browser results are recorded in the current-acceptance section above.

Native scene inputs and capture scenarios are compared between source pushes. Documentation or browser-runner-only changes retain the earlier native evidence while full headless validation still runs. New branches, missing comparison commits, changed native inputs and explicit workflow dispatches request native captures. Source runs keep separate concurrency identities so correcting the browser harness cannot cancel a long-running native capture of the unchanged game. A path comparison alone never certifies that the earlier render succeeded; its actual result and revision still require review.

Human play, real hidden-tab throttling, OS window-focus behavior, broader browser/OS coverage, exported desktop executables, reference-GPU p50/p95 performance, close-view production art, animation/audio and accessibility remain separate acceptance work. Pages publication remains an explicit revision-bound release after recorded browser acceptance; creating or merging a pull request does not deploy.
