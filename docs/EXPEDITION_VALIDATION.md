# Real-time expedition — validation record

**Review date:** 2026-12-08. **Implementation branch:** `codex/realtime-open-world`. **Runtime revision:** `d924b31188e8e61efd60f21edd7ec9b8dde5b5b6`. **Pinned engine:** Godot `4.5.1.stable.official.f62fdbde1`. This record concerns the new default expedition. Historical turn-based results retain their original scope.

## Local machine gates

The complete `python3 tools/validate.py` run passed on Linux x86_64 using an isolated development data profile.

| Gate | Observed result | Scope |
| --- | ---: | --- |
| Original asset integrity | 13 models, 24 textures, 80,078 triangles | Manifest hashes, bounds, material and import structure; no visual approval. |
| Historical survival regression | 252 checks, 0 failures | Preserves inherited provisioning, conservation, legacy save and turn simulation contracts. |
| Expedition core | 181 checks, 0 failures | Continuous movement, normalized input, deterministic weather, exposure, asynchronous jobs and strict schema-3 persistence. |
| Fixed-step clock | 12 checks, 0 failures | Equivalent state under 30/60/144 Hz frame partitions, bounded catch-up, reset and stall behavior. |
| Shared geography and projection | 120 checks, 0 failures | Swept traversal, actual public-step journeys, exact depth sampling, collision, restoration and bounded complete terrain/scenery residency. |
| Application integration | 56 checks, 0 failures | Default composition and injected input; movement, work and midtask saves; cardinal navigation; camera sightlines and the public ridge overlook; startup, focus, resume and restore time boundaries. |
| Historical first-week policies | 10,497 repeated invariant observations | Existing successful and neglect policies; not an expedition human playtest. |
| Resource pack | Export and isolated headless launch passed | Default expedition runs from its PCK without relying on loose project resources. |
| Python / page JavaScript syntax | Passed | Launcher and validator parse; `node --check web/site.js`. |

The four expedition suites contain **369 checks**. These are named structural and behavioral checks; their count is not a measure of production quality. The historical first-week count is repeated invariant observation, not 10,497 unique tests or a human play session. Raw local results are generated under `reports/local`; CI preserves reproducible outputs as workflow artifacts. The committed [evidence provenance index](../reports/expedition-evidence.json) identifies the source revisions, runs, artifacts and retained reports accompanying this review.

| Retained evidence | Scope |
| --- | --- |
| [Complete validator report](../reports/expedition-validation.json) | Asset, retained-rule, expedition-suite, syntax and packed-startup gates. |
| [Expedition core report](../reports/expedition-tests.json) | Authoritative behavior, work, weather and persistence regressions. |
| [Geography and environment report](../reports/expedition-environment.json) | Public-step journeys, shared collision/depth, projection restoration and bounded rendering residency. |
| [Final native render report](../reports/expedition-render.json) | Six ordinary captures, two separately labelled diagnostics, exact poses/times, checks, hashes and software-runner observations. |
| [Controlled shadow report](../reports/expedition-shadow-diagnostic.json) | Eight fixed-pose diagnostic treatments used to select the shadow correction. |
| [Web export report](../reports/expedition-web-build.json) | Pinned runtime export and structural output validation; actual browser play remains a separate gate. |

## Independent referee review

A separate reviewer examined the implementation and reran core, environment and application suites. The review found and closed these defects:

1. Correctly hashed JSON coordinate arrays could bypass historical solid-cell checks because JSON numbers normalized differently from native integer arrays. Coordinates now normalize before membership; actual encoded-wire regressions cover historical player/wildlife and expedition wildlife cases.
2. Terrain replacement could remove horizon coverage before incoming chunks existed. Coarse coverage now fills the full ring before detail upgrades are queued.
3. Restoring a save retained actor heading, wildlife and atmospheric presentation from a discarded future state. Restore now snaps those projections and restores detailed ground/current scenery before control resumes.
4. The follow camera checked terrain but ignored props. It now consults conservative height envelopes from the shared physical records.
5. Initial plotted paths crossed structures, steep slopes and rock clusters. Corrected authored corridors now pass continuous public-step journeys at low and crest starts.
6. Salvaging cargo hid a mesh while retaining its collision. The empty crate shell remains visible, and a tally marker distinguishes depleted stock.
7. The application and clock driver now share a 500 ms long-stall threshold. Pausing resets accumulated time and held input.
8. The HUD compass initially disagreed with the camera-forward direction. Cardinal tests now compare actual movement and compass labels; waypoints report true world bearings and distance.
9. Actual daylight captures exposed terrain shadow bands that survived the first bias correction. An eight-case fixed-pose native comparison isolated terrain self-shadowing; normal bias 4.0 removed the visible bands while preserving cast terrain and prop shadows. The comparison and rejected earlier runs are retained below.
10. Godot's browser canvas blur follows its window-focus notification path, while browser-window blur only releases engine input. The composition now handles both native notification kinds and reads a private page focus-loss counter before stepping, including brief blur/refocus events between frames. Initial page loading holds time and input until the revealed canvas first receives focus. Existing paused modals survive later focus loss.
11. A first frame after resume could charge an interval that began while paused. An independent reproducer advanced from tick 0 to tick 5 after `pause → resume → _process(0.25)`. Initial, resumed and restored first deliveries now discard that interval; the next legitimate 50 ms frame advances exactly one tick. Both 250 ms and 750 ms boundary cases pass.

The final focus change received an independent source review, pinned-script validation, and controlled Node-VM checks of the actual page event handlers, immutable getter and readiness expression. This verifies those source transitions; actual browser/WebGL interaction remains an open gate.

## Traversal evidence

These journeys use `Expedition.step()` continuously. After choosing the declared starting clock fixture, the runner grants no resources and does not teleport between waypoints. The regional clock and exposure continue throughout.

| Destination | Starting world minute | Arrival minute | Fixed steps | Health on arrival / 1000 |
| --- | ---: | ---: | ---: | ---: |
| Cairn Ridge | 0 | 23 | 948 | 1000 |
| North Relay | 0 | 25 | 1021 | 1000 |
| White Saltmarsh | 0 | 24 | 980 | 1000 |
| Old Quarry | 0 | 23 | 939 | 1000 |
| Cairn Ridge | 120 | 144 | 996 | 928 |
| North Relay | 120 | 146 | 1054 | 946 |
| White Saltmarsh | 120 | 145 | 1028 | 947 |
| Old Quarry | 120 | 144 | 977 | 948 |

Crest trials begin in a flooded opening and retain the consequences of escaping it. Successful arrival does not make all adjacent terrain safe or certify the proposed ridge-to-quarry connection. Return routes, intermediate-water and adverse-weather human navigation remain part of the production acceptance plan.

## Rendered acceptance

The native harness `tools/render_expedition.py` launches an actual renderer and captures six declared scenes: opening daylight, paused map, dusk, night, rain and a walked ridge destination. It exercises application input and public simulation steps. Some time delivery is accelerated deliberately to reach atmospheric conditions without an unattended session; the report records that fact.

The isolated workspace cannot provide a native display, and its local preview was unreachable from the available browser. Rendered execution therefore runs on the independent GitHub Actions Ubuntu runner with a virtual display and software OpenGL.

The first actual run at `ae89b65d9656bb3582abfe39bb8d633f5f6e642b` passed 43 rendered checks and wrote all six images. It used X11, Compatibility and llvmpipe (LLVM 20.1.2), at 1600 × 1000. The scenario took 352.46 seconds over 259 sampled frames; the observed frame median was 1,109.054 ms and p95 was 2,316.688 ms. These are software-runner observations. A second run of the same code exceeded its 360-second limit during the ridge sequence; its earlier captures and timeout log were preserved.

Inspection identified ground shadow banding, oversized pale reeds, a flat fog-colored clear sky, and a camera collapsing too close to the character beside ridge rocks. The corrective pass uses greater shadow depth precision and reviewed bias, original procedural reeds, conservative wet-tile water geometry, saved-clock sky updates, reduced clear-sky fog influence and safer camera clearance. A separate referee then found and fixed a first-sample camera overshoot near the refuge: the final sightline is now tested around all four building sides, with no independent endpoint lift through a wall.

The next PR merge-tree run, `1524b2369df0a64695886363075d6f72d79bcd81` from branch source `d05491c078bd7fe2a7172aebf23e3a0e59c836e7`, passed 57 checks and took 399.13 seconds including launch. The sky and reed corrections worked, and the camera retained safe clearance. The terrain bands remained, so the visual result was rejected. A source-branch run of the same code timed out at 480 seconds while still progressing through the ridge route. These failures are recorded in [review history](../reports/expedition-review-history.json), with run/artifact identifiers and digests.

### Controlled shadow investigation

[Run 48108963401](https://github.com/dovvnloading/Endless-Survival/actions/runs/48108963401), at exact source `b7dfe4cf6c69794bfb9a1a9eac4cf3a696db01d0`, produced eight native comparisons and passed **45 evidence checks**. The authoritative state, camera, sun orientation and idle pose were held fixed; the report names the only changed settings. The completed matrix took 89.15 seconds including launch. Its [raw manifest](../reports/expedition-shadow-diagnostic.json) records settings and hashes for every image.

| Comparison | Observed result and decision |
| --- | --- |
| [A: original normal bias 2.2](media/shadow-review/shadow-A-reference.png) | Regular foreground bands remained. |
| [B: normal bias 4.0](media/shadow-review/shadow-B-normal-4.png) | Visible bands cleared while avatar and house shadows remained attached. Selected for production settings and subsequently checked in the final ordinary opening and ridge captures. |
| C: normal bias 8.0 | Additional normal offset was unnecessary for the observed correction. |
| D: bias 4.0 plus depth bias 0.60 | Additional depth offset was unnecessary. |
| E: bias 4.0 with a 60 m range | Changed distance coverage and shadow appearance without a necessary benefit. |
| [F: terrain casting disabled, prop shadows retained](media/shadow-review/shadow-F-terrain-casters-off.png) | Bands cleared, isolating the terrain-casting contribution. Diagnostic only; production retains terrain casting. |
| G: sun shadows disabled | Isolating control only; never represents accepted normal game appearance. |
| [H: plain rough ground material](media/shadow-review/shadow-H-plain-ground.png) | Bands remained, arguing against a defect specific to the custom ground material. |

The selected production setting changes only normal bias from 2.2 to 4.0. Depth bias remains 0.14, range remains 100 m, and the two-split configuration, ground geometry and normal shadow casting remain intact. The four linked causal comparisons are unaltered engine PNGs. The complete eight-image matrix remains in its named CI artifact and is reproducible with `tools/render_shadow_diagnostic.py`.

### Current capture contract

The full harness waits on actual terrain/scenery readiness, retains required sky settling frames, renders every chunk transition and records live progress. Its execution allowance is now bounded at 900 seconds to accommodate the observed software-runner variation. This allowance does not pass or weaken the separate hardware frame-time target.

The six ordinary 1600 × 1000 views are opening, map, dusk, night, rain and ridge overlook. Two separate diagnostics retain the opening with sun shadows disabled and the original obstructed cairn arrival with completely normal rendering. At the cairn, a nearby rock forces a high camera because the requested low boom has only about 2.3 m clearance. The landscape view follows a real public-step walk approximately 6.7 m back along the existing route to `(-101, -78)`: **36 additional accepted steps, from cumulative step 948 to 984**. The final accepted position is `(-100.929, -78.142)` m at minute 24, tick 24. That point supports the unchanged requested 16.04° pitch and 18 m distance. The report preserves the actual journey and retains the obstructed arrival separately.

Native captures run on source pushes and manual workflow runs. PR merge trees retain all headless/import/PCK checks and explicitly disclose the separate source-branch graphical evidence. Native rendering of a merged tree is not inferred from a skipped PR graphics step.

### Final native outcome and inspected gallery

Exact runtime source **`d924b31188e8e61efd60f21edd7ec9b8dde5b5b6`** passed **63 checks, 0 failures** in [run 48112718162, native job 147641852742](https://github.com/dovvnloading/Endless-Survival/actions/runs/48112718162/job/147641852742). The run used Godot 4.5.1, X11, Compatibility and **llvmpipe (LLVM 20.1.2, 256 bits)** at **1600 × 1000**, seed **81733**. All six ordinary images and the actual-arrival diagnostic were inspected individually against the preceding rejected captures and shadow investigation.

The review found no additional blocking rendering defect in these sampled views. The regular ground bands are absent in both opening and ridge views, including the obstructed arrival. Avatar and building shadows remain attached. Clear sky/cloud structure and restrained reed silhouettes hold; the mist, night refuge and wet shoreline remain readable. This closes those observed correction items at the recorded poses and conditions. Production art, motion, broader camera coverage, actual WebGL play and target-hardware performance remain open.

![Final ordinary opening: clear sky, restrained vegetation and terrain shadows without the previous repeated bands](media/expedition-opening.png)

![Final ordinary ridge overlook reached through public movement: basin horizon, station and water channel visible at the requested camera elevation](media/expedition-ridge.png)

| Normal capture | Inspected finding |
| --- | --- |
| [Opening daylight](media/expedition-opening.png) | Previous periodic ground bands cleared; station and avatar keep contact shadows; sky and reeds retain their corrections. |
| [Paused field map](media/expedition-map.png) | Terrain chart, position/landmark markers, scale and controls are readable. |
| [Dusk and basin mist](media/expedition-dusk.png) | Shelter, steps, player and shoreline remain legible as mist establishes distance. |
| [Night at the refuge](media/expedition-night.png) | Local warm illumination preserves the shelter and nearby ground against the darker landscape. |
| [Coastal rain](media/expedition-rain.png) | Rain streaks and wet water/ground response are visible, with readable refuge and shoreline contrast. |
| [Walked ridge overlook](media/expedition-ridge.png) | Ground bands cleared; horizon, station and channel are visible after the 36-step return to the preceding route waypoint. |

The following diagnostics are deliberately separate from the six ordinary gallery views:

| Diagnostic | Treatment and interpretation |
| --- | --- |
| [Opening with sun shadows disabled](media/expedition-opening-shadows-disabled-diagnostic.png) | Explicit rendering treatment at the opening pose/time. This is an isolating comparison, not normal game appearance. |
| [Actual ridge arrival with obstruction](media/expedition-ridge-arrival-obstruction-diagnostic.png) | Normal game rendering with no treatment, retained before the overlook walk. Nearby cairns raise the camera to 50.42° at the same requested bearing and 18 m distance; the avatar remains visible and the previous ground bands are absent. |

The final scenario recorded **179 sampled frames**, **635.985 seconds** of scenario time and **649.504 seconds** including launch. Observed frame times were **p50 2,448.884 ms** and **p95 6,690.578 ms**. These are software-runner measurements that include this specific capture/streaming workload. They do not meet or establish the proposed hardware frame-time budget, and changes to framing, shadow precision, capture coverage and execution prevent a like-for-like improvement claim against earlier runs.

Remaining visible art limitations include sparse/repeated scatter, angular character and rock forms, smooth distant terrain, simple cloud silhouettes and repetitive procedural water response. Keep those production tasks open even though the identified rendering defects are corrected in the reviewed images.

## Browser and distribution boundary

The recorded runtime web release was exported after the referee corrections: **58,849,548 bytes**, with the pinned official runtime, relative asset checks and successful PCK/WASM validation. [PR build 48112730026](https://github.com/dovvnloading/Endless-Survival/actions/runs/48112730026) passed at merge-tree source `b389b1736dcc3d0fde079d0ad792cbadd202ad9c`, incorporating runtime branch `d924b31188e8e61efd60f21edd7ec9b8dde5b5b6`. Its [unaltered report](../reports/expedition-web-build.json) records a clean source worktree and each output hash. This is structural evidence, not browser-play acceptance. Later documentation/cover changes can produce a different total without changing that recorded build.

No new expedition deployment or live browser interaction is claimed. The existing Pages site follows `main`; this branch does not publish. Actual browser movement/work, tab/canvas focus, resize/fullscreen, midtask save/reload/load, portable download/import and error-path acceptance remain open. Historical browser results are preserved in WEB_VALIDATION.md and apply only to their named revision.

## Deliberate limits

- Characters, buildings, creature locomotion, work animation, materials and audio remain provisional. New atmospheric and terrain effects do not certify AAA art.
- Physiology remains conservative by completed world minute. A rest begun between boundaries takes its exact tick duration but can forgo one minute of recovery credit. Pending exposure and work survive saves exactly.
- Weather uses seeded blended regional fronts. It is not a fluid, cloud, atmospheric or spatial microclimate simulation.
- Two inherited grazers retain coarse ecological updates. Distant discoveries do not yet provide a complete content or encounter economy.
- Interior access, production interaction motion, control remapping, controller support, text scaling and comprehensive accessibility are open.
- Target-GPU profiling, real audio listening, native executable acceptance, cross-platform replay and human expedition balance have not passed merely because automated tests pass.

The [production plan](OPEN_WORLD_PRODUCTION_PLAN.md) turns these limits into sequenced work and measurable gates.
