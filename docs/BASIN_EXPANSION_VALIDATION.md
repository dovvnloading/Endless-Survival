# Basin Circuit — validation and review record

**Date:** 2026-12-08. This record belongs to the 1,536 m Basin Circuit expansion following the merge of [PR #1](https://github.com/dovvnloading/Endless-Survival/pull/1) at `0a3931b8b5001bc4c1d32511ae1015336ee9287b`. It does not replace the earlier [expedition evidence](EXPEDITION_VALIDATION.md) or promote those images and counts to this runtime.

## Scope and execution status

The new implementation is being checked as a coherent geography, finite-economy, persistence and presentation increment. The current source expands the region to 2.359296 km², with five districts, 20 sites, 24 connections, four restorable camps and a complete survey-and-return commission. [BASIN_EXPANSION](BASIN_EXPANSION.md) specifies the behavior; the [generated plot](media/expanded-basin-plan.svg) records exact coordinates and 9,515.515 m of route polylines, counting shared approach spurs within each route.

The combined local gate **passed** on the pinned Godot 4.5.1 Standard engine. [The retained report](../reports/basin-expansion-local.json) contains the complete machine summaries, public journey, atlas observations and SHA-256 hashes of source/test inputs. It identifies the merged base and explicitly records that this first run exercised the uncommitted expansion tree. Native gallery and actual exported-browser execution are separate gates and are not claimed until their runs complete and their output is reviewed.

| Combined local gate | Passing checks / result |
| --- | ---: |
| Expedition rules and strict saves | 181 |
| Fixed-clock delivery | 12 |
| Fieldwork and authentic migration | 106 |
| Atlas routes, geometry and residency | 336 |
| Camera structural volumes | 26 |
| Complete public-step journey | 124 |
| Environment, exposure and geography | 132 |
| Application/UI integration | 81 |
| **Expedition total** | **998** |
| Retained historical simulation suite | 252 |
| Historical first-week invariant observations | 10,497 |
| Original asset integrity | 13 models, 24 textures, 80,078 model triangles |
| Exported resource pack | 19,487,396 bytes; isolated packed startup passed |

These counts have different scopes; repeated first-week observations are not 10,497 distinct scenarios. The clean combined atlas run completed in 93.66 seconds and the public-step journey in 66.16 seconds. CPU test execution is accelerated and headless; neither measurement establishes playable renderer frame delivery.

After reviewing the first native gallery, the complete local gate passed again with **5,037 expedition checks**: the earlier 998, 2,920 seam checks, 1,115 scenery checks and four additional atlas-layout integration assertions. Historical regression and first-week observations still passed, as did the isolated startup of the 19,490,500-byte resource pack. [The visual-fix report](../reports/basin-expansion-visual-fixes.json) preserves this complete run, targeted geometry/distribution results, the repeated full public journey and 59 exact source/test/configuration hashes. This source is based on `6ea8cde1be2a1d1784f83b36ce2297d216df352e`; the report labels its corrected working tree and does not claim pending native or browser results.

The subsequent graphics-selection increment also passed the full local gate: **5,053 expedition checks**, with integration increasing from 85 to 101. The historical suites, full public journey and isolated exported-pack startup still passed. [Its retained report](../reports/basin-expansion-graphics.json) records the complete results and 64 exact source/test/configuration hashes, based on `ba25e31f63b48f23aaf5ecc18ed51a0d936a06b2`. Rendering presets were functionally exercised through ordinary GUI/keyboard controls; this report does not substitute for actual native/browser observations.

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
- Review of the first seven native expansion frames found thin sky gaps where the 4 m terrain perimeter met the 16 m horizon. New seam geometry joins the two actual edge surfaces, handles either height ordering and crossings, and stays below 1,280 triangles. Its focused regression passed 2,920 checks, including 2,865 ray/triangle span probes from nine positions; corrected native pixels still require a new capture.
- The original linear scenery hash also produced obvious diagonal prop bands in the new districts. Outer chunks now use nonlinear deterministic integer mixing; original chunks retain their exact hash and records. The focused 1,115-check suite covers 13,653 regenerated outer records, distribution across 470 populated chunks, all 1,109 retained original records, and exclusion of new prop footprints from the old save region. This protects placement and compatibility, not ecological plausibility.
- The first atlas capture selected Ashbound correctly but left its catalog row offscreen: its initial scroll request ran before the hidden list acquired a usable layout. Deferred show/resize handling now reveals the whole selected row after layout. Integration passed 85 checks, including first-open and filter transitions; the native capture now asserts and records the resolved row rectangle and scroll position.

## Native frames and browser acceptance

`tools/render_atlas.py` produces seven actual native 1,600 × 1,000 images: the complete atlas, Ashbound Refuge before/after an ordinary 1,200-tick repair, and the four outer landmarks. Distant placement is explicitly declared as a validated save fixture. Capture reports record engine, renderer/device, time, weather, position, camera, fieldwork, residency, run identifier and PNG hashes. The separate public journey establishes walking; fixture captures do not.

`tools/test_expedition_browser.py` exercises the actual exported WebGL runtime through ordinary input and the existing five-request bridge. It records exported state comparisons for pause/map/focus/stall, real downloads/imports, browser-local mid-drink save/reload/load, exact one-time spending and invalid-import preservation. It uses no arbitrary gameplay state bridge. See [WEB_BUILD](WEB_BUILD.md) for the pinned runner setup.

The local workspace has no usable Chromium payload; its system command is only a wrapper. The official matching browser download returned HTTP 403. Native X startup also cannot create its required temporary lock under the available permissions. These are local execution limits, not passing browser/native results. CI is configured to run the real native gallery and actual browser interaction in suitable environments and retain the resulting reports and frames.

The first [source-native CI run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48169442721) completed successfully at `90c8a3d89446f8c423ab7037c2eba61356b9eee5`: 63 ordinary expedition input/render checks, 48 atlas-gallery checks and seven new gallery frames on Godot 4.5.1 Compatibility, llvmpipe LLVM 20.1.2, X11, 1,600 × 1,000. The downloaded foundation artifact was verified against SHA-256 `c1158a0816960db28343d10864991e503baf47cf0faffff48319bd9da21b27c1`. All seven gallery frames were inspected. Roof restoration and its cistern connection were visible, but the seam, scatter and first-layout defects above were found despite passing assertions. Those frames remain evidence of that earlier source, not visual acceptance of the corrected implementation.

The first [browser CI run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48169448774) passed full validation, template checks and web export, then failed before launch with zero browser checks: Chromium's temporary Unix socket path was 124 bytes, beyond the platform limit. The harness now uses the ignored `build/t` directory for both browser and driver temporary files, reducing that exact CI path to 104 bytes, with an explicit preflight limit. This is a test-runner correction; the game source is unchanged.

The [second browser run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48171191645) launched actual Chromium 151.0.7922.34 with ANGLE Vulkan SwiftShader at 1,280 × 800, passed launch and exact opening-position checks, then timed out before its movement assertion. Its actual opening image says “Paused after a long frame”; the portable state contains one fixed tick and no movement. There were no page errors. The report did not preserve which of the intervening focus/resume waits timed out, so a persistent rendering bottleneck remains a hypothesis rather than a proved diagnosis. The next harness revision records named waits, bounded frame-gap observations and failure state before browser teardown. Clock, focus and long-stall safeguards remain unchanged. This run does not establish browser acceptance.

The [diagnostic browser run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48174931583), from source `ba25e31f63b48f23aaf5ecc18ed51a0d936a06b2`, resolved that uncertainty. Resume reached the published live state and ordinary S input was delivered, but the movement/time assertion failed. Between 30 and 150 seconds after navigation, all 101 recorded frames exceeded 500 ms: 1,166.6–1,233.3 ms gaps, median 1,183.4 ms. The document remained focused and visible with the canvas active. Startup also had longer gaps, but waiting for initial loading would not remove this sustained software-rendering cost. The default Quality setting does not pass this software-WebGL movement gate.

The public graphics presets in [ADR-025](DECISIONS.md#adr-025-offer-explicit-rendering-tiers-without-changing-time-or-geography) address rendering cost without changing simulation or weakening the long-frame guard. The focused integration suite passed 101 checks, including byte-identical midtask saves across real GUI/keyboard preset changes. The next browser run explicitly selects Performance through the public paused G control and records that scope. Default Quality remains the native gallery reference. No performance gain or browser pass is claimed until that run is observed.

Native scene inputs and capture scenarios are compared between source pushes. Documentation or browser-runner-only changes retain the earlier native evidence while full headless validation still runs. New branches, missing comparison commits, changed native inputs and explicit workflow dispatches request native captures. Source runs keep separate concurrency identities so correcting the browser harness cannot cancel a long-running native capture of the unchanged game. A path comparison alone never certifies that the earlier render succeeded; its actual result and revision still require review.

Human play, real hidden-tab throttling, OS window-focus behavior, broader browser/OS coverage, exported desktop executables, reference-GPU p50/p95 performance, close-view production art, animation/audio and accessibility remain separate acceptance work. Pages publication remains an explicit revision-bound release after recorded browser acceptance; creating or merging a pull request does not deploy.
