# Real-time expedition — validation record

**Review date:** 2026-12-08. **Implementation branch:** `codex/realtime-open-world`. **Pinned engine:** Godot `4.5.1.stable.official.f62fdbde1`. This report concerns the new default expedition, not the earlier turn-based browser build. Source revision and remote rendered evidence are recorded below as they become available.

## Local machine gates

The complete `python3 tools/validate.py` run passed on Linux x86_64 using an isolated development data profile.

| Gate | Observed result | Scope |
| --- | ---: | --- |
| Original asset integrity | 13 models, 24 textures, 80,078 triangles | Manifest hashes, bounds, material and import structure; no visual approval. |
| Historical survival regression | 252 checks, 0 failures | Preserves inherited provisioning, conservation, legacy save and turn simulation contracts. |
| Expedition core | 181 checks, 0 failures | Continuous movement, normalized input, deterministic weather, exposure, asynchronous jobs and strict schema-3 persistence. |
| Fixed-step clock | 12 checks, 0 failures | Equivalent state under 30/60/144 Hz frame partitions, bounded catch-up, reset and stall behavior. |
| Shared geography and projection | 113 checks, 0 failures | Swept traversal, actual public-step journeys, exact depth sampling, collision, restoration and bounded complete terrain/scenery residency. |
| Application integration | 26 checks, 0 failures | Default composition and injected input, movement, modal pause, held-key clearing, idle progression, quick use, midtask disk save/load, rejected import, cancellation and cardinal compass/waypoint correctness. |
| Historical first-week policies | 10,497 repeated invariant observations | Existing successful and neglect policies; not an expedition human playtest. |
| Resource pack | Export and isolated headless launch passed | Default expedition runs from its PCK without relying on loose project resources. |
| Python / page JavaScript syntax | Passed | Launcher and validator parse; `node --check web/site.js`. |

These are named structural and behavioral checks. Their count is not a measure of production quality. Raw local results are generated under `reports/local`; CI preserves reproducible outputs as workflow artifacts. A final committed evidence snapshot accompanies the completed review.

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

The isolated workspace cannot provide a native display, and its local preview was unreachable from the available browser. Rendered execution therefore runs on the independent GitHub Actions Ubuntu runner with a virtual display and software OpenGL. Capture inspection and results are pending the first remote run. Software-runner timing must not be represented as a target-GPU benchmark.

## Browser and distribution boundary

The web release was exported again after the referee corrections: **58,841,397 bytes**, with the pinned official runtime, relative asset checks and a successful PCK/WASM validation. This is structural evidence, not browser-play acceptance. Remote PR build evidence is recorded separately.

No new expedition deployment or live browser interaction is claimed. The existing Pages site follows `main`; this branch does not publish. Actual browser movement/work, tab/canvas focus, resize/fullscreen, midtask save/reload/load, portable download/import and error-path acceptance remain open. Historical browser results are preserved in WEB_VALIDATION.md and apply only to their named revision.

## Deliberate limits

- Characters, buildings, creature locomotion, work animation, materials and audio remain provisional. New atmospheric and terrain effects do not certify AAA art.
- Physiology remains conservative by completed world minute. A rest begun between boundaries takes its exact tick duration but can forgo one minute of recovery credit. Pending exposure and work survive saves exactly.
- Weather uses seeded blended regional fronts. It is not a fluid, cloud, atmospheric or spatial microclimate simulation.
- Two inherited grazers retain coarse ecological updates. Distant discoveries do not yet provide a complete content or encounter economy.
- Interior access, production interaction motion, control remapping, controller support, text scaling and comprehensive accessibility are open.
- Target-GPU profiling, real audio listening, native executable acceptance, cross-platform replay and human expedition balance have not passed merely because automated tests pass.

The [production plan](OPEN_WORLD_PRODUCTION_PLAN.md) turns these limits into sequenced work and measurable gates.
