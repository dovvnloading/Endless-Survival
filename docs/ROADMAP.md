# Endless Survival — Roadmap

**Updated:** 2026-12-08. The owner has changed the product to continuous real-time exploration. The current E-series sequence below supersedes the former long-turn milestone order; retained M0–M4 sections are historical planning/evidence. This is an acceptance-driven sequence, not a release-date promise.

## Status language

- **Implemented:** source exists and its stated behavior has been exercised.
- **Verified:** the named evidence passed on the named environment.
- **In integration:** pieces exist, but the complete player-facing path has not yet been accepted.
- **Open:** planned work or an unmet gate.
- **Provisional:** usable for a stated purpose, with explicit quality limitations; not production approval.

Local tests, remote CI, exported builds and rendered art review are separate evidence. Update this document when those outcomes are actually observed; do not infer one from another.

## Current expedition sequence

The [Basin Circuit contract](BASIN_EXPANSION.md) provides the current geographic plot, authored routes and persistent fieldwork. The current region is 1,536 × 1,536 m with direct exploration, seeded weather, a saved day/night cycle and five purposeful districts. The [initial open-world plan](OPEN_WORLD_PRODUCTION_PLAN.md) retains the reviewed PR #1 design and broader production gates. These systems do not certify AAA art, a dense inhabited world or target-hardware performance.

### Current increment — Exploration interface and release correction

Source changes now provide walking consumption, compact edge HUD, clickable quick-use supplies, a live work sidebar, fitted reading/pause panels and an atlas heading marker. The wider, lower camera sees to 1,400 m using a fixed background from the same geography; the four outer witnesses remain visible to 1,250 m. Public Minimum explicitly disables sun shadows, with the other three presets and fresh sessions restoring them. Playable geography, content identity, finite resources, schema-4 persistence and the 500 ms stall pause remain unchanged.

Inspection found the public Pages site still serving the historical command interface despite the real-time source having merged. The delivery correction adds source revision stamping and a content-addressed pack. **The public site was verified serving accepted revision `4b8818037d8fcfd162b024a3c68a06eb96215ff4` after [deployment run 48222609816](https://github.com/dovvnloading/Endless-Survival/actions/runs/48222609816).** [Live-site evidence](REALTIME_RELEASE_VALIDATION.md#live-public-verification) and the [current release record](REALTIME_RELEASE_VALIDATION.md) separate verified HTTP identity, public-URL CI smoke checks and the blocked local/cloud attempts. Earlier E0/E0.5 counts and screenshots remain evidence for their original revisions; they do not approve this new camera, interface or release.

The final export passed 55 automated browser checks in public Minimum, including observation of the actual sun-shadow flag, captured-pixel resize checks and preservation of the paused map through export. Opening/work, distant terrain and landmark captures were reviewed separately from the resized browser, map and active-play frames. Human route choice, smooth target-device performance, production animation and stronger environment craft remain open.

### E0.5 — The Basin Circuit expansion

**Owner request:** review/merge PR #1, then build a large exploration increment. PR #1 is merged; expansion implementation and observed acceptance are tracked in [BASIN_EXPANSION_VALIDATION](BASIN_EXPANSION_VALIDATION.md).

| Workstream | Implemented expansion | Remaining acceptance |
| --- | --- | --- |
| Geography | Nine times the previous area, 20 sites, 24 routes, four outer circuits and four connecting roads; original inner terrain preserved | Review route readability and landscape density through human exploration, including shortcuts and boundaries. |
| Useful destinations | Four restorable waystations, seven finite caches, eight observations and the nine-part return-and-report commission | Observe alternative route choices, reserve value, shelter duration and maintenance burden. |
| Persistence | Strict schema 4, authentic schema-3 midtask migration, finite quotes, distant rain collection and exact save checkpoints | Broader platform replay, backups, crash recovery and long-duration human saves. |
| Navigation and environment | Full atlas with filter/zoom/pan/progress, contextual fieldwork, distinct outer structures, stateful repairs and bounded horizon; current six ordinary and seven atlas native views inspected | Production character/work animation, close-view materials, controller/remapping/text scale and sound design. |
| Graphics choices | Public session-only Quality/Balanced/Performance/Minimum presets; paused selection preserves the complete simulation and save. Current native Quality and 32-check Minimum browser scenarios passed | Minimum measured about 3.67 software-rendered FPS. Smooth play, reliable Performance across software runners, Quality browser play and named-hardware profiling remain open. Retain all clock/focus/stall safeguards. |
| Evidence | Current 5,055-check local expedition gate, complete public-step circuit, 63 native input/render checks, 49 gallery checks and 32 actual Minimum browser checks | Historical Performance pass and later unchanged-source failure remain retained. Broader browsers, OS focus/hidden-tab behavior, exported desktop executables, target-GPU performance and human acceptance remain separate. |

**Observed native baseline:** [run 48176965559](https://github.com/dovvnloading/Endless-Survival/actions/runs/48176965559), at graphics runtime `533267ad5cfba1cccb1c05fd7d35d69f942e6f0b`, passed all 63 expedition input/render checks and 49 atlas-gallery checks. All seven 1,600 × 1,000 Compatibility/llvmpipe gallery frames were inspected with no functional rendering blockers in those views. Every capture used default Quality: 1.0 3D scale, 4× MSAA and a 4,096-pixel directional shadow atlas. Production anatomy, close materials, motion, landscape density and target-hardware performance remain open. [BASIN_EXPANSION_VALIDATION](BASIN_EXPANSION_VALIDATION.md#native-frames-and-browser-acceptance) retains the exact artifact and review scope.

The earlier [correction run 48174924215](https://github.com/dovvnloading/Endless-Survival/actions/runs/48174924215) at `ba25e31f63b48f23aaf5ecc18ed51a0d936a06b2` also passed 63 input/render and 49 gallery checks. Its seven reviewed images first established the sampled horizon-gap, diagonal-row and offscreen Ashbound-selection repairs, with correct roof/cistern state. It remains evidence for that preceding revision.

**Observed browser baseline:** [run 48176978142](https://github.com/dovvnloading/Endless-Survival/actions/runs/48176978142) passed all 30 checks on clean PR merge checkout `354416b108b21107caa492193ea656eccf8854b8` for candidate `533267ad5cfba1cccb1c05fd7d35d69f942e6f0b`. Ordinary input, pause/focus/stall boundaries, portable export/import and browser-local midtask save/reload/load passed on the public Performance preset, with no runtime errors. Pages deployment was skipped. Quality was observed at startup; the completed behavior checks use Performance and establish no target-GPU throughput. The earlier pre-preset `ba25e31` diagnostic, with `source_dirty: true`, retains its separate provenance rather than measuring this candidate's Quality preset.

**Retained software failure:** the evidence-only `ab1a55a` follow-up, tested through clean merge `4fe42bac`, passed eight checks then timed out at its first resume. All 334 measured frames exceeded 500 ms, with median window-p50 583.2 ms; movement and persistence checks were not reached. Preserve the [raw failure](../reports/basin-browser-performance-failure.json) and [provenance](../reports/basin-browser-performance-failure-provenance.json). [ADR-026](DECISIONS.md#adr-026-retain-the-stall-safeguard-and-provide-an-explicit-software-fallback) introduces public Minimum at 25% 3D scale/no MSAA/512-pixel shadows and removes redundant shader/camera work. Existing presets, fresh-session Quality and the 500 ms safeguard remain unchanged.

**Current observed scope:** source `189da83aa1c997eb733d587a246a4845a3c805b1` passed [native run 48185553988](https://github.com/dovvnloading/Endless-Survival/actions/runs/48185553988) with 63 input/render and 49 atlas-gallery checks; all 13 Quality frames were reviewed with no new rendering defect in the sampled views. [Browser run 48185562474](https://github.com/dovvnloading/Endless-Survival/actions/runs/48185562474), using clean merge `b6fc3c34d48057e17688614043e250ce69aa46f9`, passed 32 Minimum checks in 396.073 seconds. Measured complete windows averaged 3.67 FPS, with median window-p50 266.6 ms, maximum 350 ms and no unintended gap above 500 ms; the deliberate 766.7 ms stall still paused. The [current provenance](../reports/basin-minimum-ci.json) and [frame analysis](../reports/basin-browser-minimum-frame-analysis.json) retain exact scope and exclusions. This functional software result does not certify smooth play or isolate a shader speedup. Publication still requires the explicit revision-bound release gate.

The complete automated circuit is feasible from normal starting resources, but its conservative policy uses many shelter rests and retains a large survival margin. Treat that as a balance question to investigate, not evidence of an engaging final economy. The next production work remains the E1/E2 quality and consequence gates below, now exercised across the larger basin.

### Recorded E0 — Replace turn-based play with a coherent regional expedition

The following table and native captures describe the original PR #1 runtime. Their counts, geography, schema and then-open browser obligations are historical evidence. The expanded runtime's later native and Performance browser observations are recorded in E0.5 above.

| Workstream | Current implementation status | Acceptance obligation |
| --- | --- | --- |
| Default runtime and input | Implemented and exercised by composition/native smoke: `expedition_main.gd`, fixed 20 Hz stepping, continuous walk/sprint, perspective follow/orbit camera, contextual work and paused map/journal/guide | Retain the tested focus/stall/resume and navigation contracts; complete actual browser, exported-desktop, compact-layout and human-input acceptance. No Enter-to-commit flow. |
| Authoritative simulation | Implemented and core regression exercised: 40 ticks/world minute, integer fine position, pending exposure, finite cancellable work, stamina and wetness | Keep deterministic replay across frame partitions; reject invalid actions; verify exact work timing and no reward duplication. Whole-minute survival precision remains explicit. |
| Region and route plot | Implemented: eight site anchors in a bounded 512 m region; all four outward corridors passed continuous public-step journeys from low/crest fixtures; walked ridge overlook captured | Complete intermediate-tide and adverse-weather return journeys; inspect all landmarks, boundaries and footing in motion. Scenic destinations remain provisional content. |
| Weather and daylight | Implemented: seeded blended fronts, precipitation-driven catchment/exposure, persistent dampness and saved-clock solar/moon/sky projection; final clear/dusk/night/rain stills inspected | Review representative conditions in motion and on target devices; retain approximate climate/hydraulic scope and one authoritative weather sample. |
| Persistence | Implemented and strict save regressions exercised: schema 3, separate expedition slot, midtask/subminute continuation and atomic replacement | Preserve invalid-import state, exact resource accounting and explicitly incompatible historical watches. |
| Bounded rendering | Implemented: 64 m chunks, 25-chunk terrain residency, nearby scenery and complete queued coverage; restore/camera checks and native traversal exercised | Measure transition cost, retained memory and frame delivery on target hardware; inspect wider motion coverage. Bounded count alone does not pass a frame budget. |
| Build and evidence | Verified named machine gates: **369 expedition checks**, retained rules, packed startup and structural web export; **63 native checks** plus inspected six-view gallery at runtime `d924b31` | Preserve [exact evidence and scope](EXPEDITION_VALIDATION.md); actual browser play, exported-desktop session and production hardware/art approval remain open. |

**E0 exit:** a player can walk a coherent route, observe changing conditions, perform/cancel useful work, pause safely, save mid-experience and resume identically. The actual current scene must be captured and inspected. All remaining art, hardware and browser gaps remain visible. Historical command-policy survival is supporting rule evidence, not a real-time human playtest.

**Recorded E0 delivery:** the implementation and its named automated checks and native captures are observed at runtime **`d924b31188e8e61efd60f21edd7ec9b8dde5b5b6`**. [Native run 48112718162, job 147641852742](https://github.com/dovvnloading/Endless-Survival/actions/runs/48112718162/job/147641852742) passed **63 checks, 0 failures**. Its ordinary [opening](media/expedition-opening.png), [map](media/expedition-map.png), [dusk](media/expedition-dusk.png), [night](media/expedition-night.png), [rain](media/expedition-rain.png) and [ridge](media/expedition-ridge.png) were inspected individually. The ground bands, flat clear sky, bright reed clusters and missing overlook composition were corrected in those sampled views; production-art approval remains open.

The [shadow-disabled opening](media/expedition-opening-shadows-disabled-diagnostic.png) is a diagnostic treatment. The [actual obstructed ridge arrival](media/expedition-ridge-arrival-obstruction-diagnostic.png) preserves normal game rendering before the **36-step** walk back toward the preceding waypoint (**948 → 984** cumulative steps), where the requested landscape camera clears the cairns. Both remain separate from the ordinary gallery. The [provenance index](../reports/expedition-evidence.json), [raw native report](../reports/expedition-render.json) and [validation review](EXPEDITION_VALIDATION.md) record the evidence and earlier rejected runs.

This native evidence is **1600 × 1000 Compatibility on llvmpipe**, seed **81733**. The software scenario sampled **179 frames** over **635.985 s** (**649.504 s** including launch), with **p50 2,448.884 ms / p95 6,690.578 ms**. It establishes no target-GPU performance result or improvement against differently configured earlier captures. At this checkpoint, end-to-end human play, actual browser/exported-desktop sessions and the E1–E3 production gates remained open; the later Performance browser smoke is scoped in E0.5.

### E1 — Earn the production visual and traversal benchmark

Prioritize a credible human locomotion/contact set, anatomically reviewed grazer motion, purposeful work animations, stronger shelter/shoreline materials and distinctive destination silhouettes. Review neutral close views and motion as well as atmospheric wide views. Improve repeated scenery and boundary readability before adding more destination icons.

Establish a named desktop GPU/CPU/driver configuration and a repeatable 1080p journey. Measure p50/p95 frame times, residency, geometry and memory; assess the 16.7 ms p95 target without substituting software-rendered timings. Exercise exported desktop executables and extend the observed browser behavior across the supported browser/preset matrix. The automated Performance smoke does not complete human route play, OS focus/hidden-tab coverage, production-art review or a hardware frame budget.

### E2 — Make journeys produce richer consequences

Add a coherent enterable refuge and physical work/contact, then one human obligation or richer local ecological interaction that changes a journey. Give forecasting useful uncertainty and deepen weather/exposure only when it creates understandable decisions. Observe real players for repeated maintenance burden, route alternatives and return-trip tension. Accessibility, control remapping, audio/listening review and broader device coverage belong in this work, not an assumed final polish pass.

### E3 — Persistent connected regions and production slice

A second region requires explicit identity, persistent local history, conserved resources and tested unloaded/catch-up rules. The current render ring does not supply those simulation semantics. Expand only after a second place has a concrete gameplay purpose and representative performance is measured. Complete supported-platform, save recovery, content, motion/audio and human-playtest gates before promoting the slice to production quality.

## Historical milestone record

The following M0–M4 entries preserve the founding direction, measured past checkpoints and formerly planned dependencies. References here to free planning, committed long turns, the small basin or a future dynamic-weather model describe those earlier revisions. They do not override E0–E3 or instruct the current expedition to return to turn-based play. Old local/CI/browser counts are evidence for their named checkpoints only.

## Historical M0 — Founding standard and Witness Nine

**Purpose:** Establish an original world, a reproducible repository and one playable environment where long actions have causal consequences.

| Workstream | Current status | Acceptance and evidence |
| --- | --- | --- |
| Creative direction and living bibles | Established founding direction | The Sounding has explicit physical rules, a functioning culture, challenged alternatives and an authored scene brief. Future work uses these documents. |
| Engine and module boundaries | Implemented foundation | Pinned Godot 4.5.1; content, simulation, persistence and presentation have explicit ownership. No frame-driven survival state. |
| Long-turn core | Verified locally | 126 behavioral checks pass on the pinned engine, including replay, invalid commands, route constraints, interrupted rewards, exposure, death and independent ecology. |
| Save foundation | Verified locally | Full-state round trip and subsequent RNG continuation; malformed, inconsistent, oversized and future data reject without replacing live state; staging failure retains the prior good file. |
| CPU baseline | Measured locally | 1,000 accepted commands with stated workload, machine, timings and exclusions. It is not a GPU or open-world benchmark. |
| Asset source and exports | Integrity verified; art provisional | Ten original GLBs, 24 source maps, embedded compressed runtime textures and reproducible Blender source. Actual scale/material/scene views were inspected; production character and material approval remains open. |
| Terrain, camera and world projection | Native integration verified | Low/high-water and detail captures; shared terrain shelves, depth-driven shallows, camera controls and terrain-following interpolation. Rendering uses only the route actually reached after interruption. |
| HUD, input and feedback | Native integration verified | 24 rendered checks pass, including mouse planning, free camera movement, focused-button Enter/Space, J note folding, work, integrated save/load and zero-step interruption presentation. Acoustic listening and a complete access review remain open. |
| Rendered benchmark | Captured and critiqued; production art gate open | Actual 1600×1000 low/high/detail evidence, software OpenGL metrics and a successful software Vulkan Forward+ capture. The scene remains foundation art; target hardware and production realism are unapproved. |
| Reproducible automation and build | Remote CI and resource pack verified | Fresh Ubuntu bootstrap, assets/core/benchmark, PCK export and source-isolated packed startup passed. Native executable export and platform testing remain separate open gates. |

### M0 exit criteria

1. A fresh documented setup opens the game without untracked dependencies or machine-specific paths.
2. The player can survey, recover cargo, forage, use shelter, drink, treat bleeding and wait through changing conditions; invalid and interrupted paths explain themselves.
3. Camera and inspection consume no simulation time. Waiting changes tide, needs and wildlife.
4. A saved watch reloads into the same state and continues deterministically.
5. The actual scene is captured and critically reviewed against the art bible. Failed gates stay explicit; provisional art is never described as final.
6. The repository contains meaningful source increments, documented limitations, a validation record and a sustainable next task.

**M0 does not close:** production character art, Forward+ hardware performance, indefinite provisioning, complex anatomy, combat, social encounters or regional streaming.

## Historical M1 — Convincing inhabited place and sustainable first week

**Dependency:** M0 interaction and reproducibility gates.
**Priority:** highest after the foundation.

Improve Witness Nine until it supports a complete, understandable survival cycle and a stronger visual benchmark. **M1 is open.** The first mechanical provisioning pass is locally verified; it does not close the art, hardware or engaging-play gates.

| Priority | Work | Acceptance criteria |
| --- | --- | --- |
| P0 | Establish target desktop hardware and Forward+ art tier | Record GPU/CPU/driver, 1080p settings, repeatable camera path, p50/p95 frame times, scene counts and memory. Meet the art bible's visibility/material gates and assess the 16.7 ms p95 target. |
| P0 | Character and creature craft | One credible human and one grazer pass anatomy, scale, close-view, contact and locomotion review. No rigid sliding representation is promoted by implication. |
| P0 | Complete the shoreline/shelter view | Consistent water contact, physically readable materials, plausible structure and a stronger light hierarchy. At least score 3 in every relevant vertical-slice category; record remaining defects. |
| P0 | Sustainable provisioning loop — mechanical pass verified locally | A finite cistern, repaired rain catchment, usable food, reed fuel and six-hour rest now support two seven-day command policies with conserved resources. The no-repair control fails provision. Complete a human playtest of command burden and meaningful alternatives; an automated survivor is not the full acceptance gate. |
| P1 | Knowledge and forecast value | Surveying changes a real planning decision. Explain what is observed, forecast and unknown without exposing hidden certainty or arbitrary surprises. |
| P1 | Better injury and exposure | Add a small useful injury distinction and wetness recovery, with visible causes, treatment costs and persistent consequences. Avoid a large medical catalogue before the distinction changes play. |
| P1 | Input and presentation access | Keyboard coverage, control remapping, text scaling, sound-independent warnings and tested smaller-window layouts. Document remaining accessibility limits. |

**Exit evidence:** an observed first-week playtest, a reproducible scenario/replay, accepted benchmark captures and target-hardware timings. If the core decision loop is tedious or one route dominates, revise it before adding a new biome.

### First M1 pass: what is established and what remains open

- **Mechanical provisioning:** the fixed rain schedule replenishes only a repaired collector, at one water per 90 rainy minutes, with six-unit storage and no banked overflow. Drawing is a transfer. Root access stock is capped; food requires harvested roots and reed fuel. The repair consumes the single cargo's fittings. See [M1 Economy](M1_ECONOMY.md) for exact rates and source references.
- **Sustained deterministic evidence:** `tests/first_week.gd` passes 6,448 repeated invariant observations across two viable policies and one neglect control. The two successful runs reach 10,428 and 10,427 minutes in 129 and 125 committed intents, respectively. Their day-three disk checkpoints match every subsequent result, full state and RNG state against uninterrupted runs. The control exhausts its water and reaches urgent thirst at minute 2,187; it is a provision failure while alive, not a claimed death.
- **Condition and persistence behavior:** the core suite at this checkpoint had 222 passing checks, including rain exposure, finite recipes and catchment, long-rest needs interruption, conditional health recovery without one-minute critical-rest repetition, and validated schema-1/content-v2 migration into schema 2. The founding M0 and first M1 counts remain historical evidence of their checkpoints; the browser/preparation pass below expands them.
- **Native presentation integration verified:** 55 rendered checks cover the healthy provisioning loop, actual work-button input, broken/repaired gutter state, the cistern pointer, rain, saved-clock night lighting, HUD bounds and integrated saves. Normal and neutral close captures are inspected; all assets remain provisional under the art gate. The later stable critical-rest correction is covered by focused core regressions; no injury animation acceptance is implied. See the current validation review for retained evidence.
- **Design concern:** each successful policy still spends 67 committed intents on provision/treatment maintenance over approximately 7.24 days, about 9.25 per day, in addition to travel and rest. Both preserve full health and settle into a dominant safe-refuge routine. This is a functioning survival budget, not evidence that those repeated decisions are enjoyable. Observe a player before increasing feature breadth.

Next acceptance work should address readability and tedium within this place, finish the visual review, and measure the named desktop hardware tier. Do not mark M1 complete merely because the machine gates pass.

### Browser and preparation pass

At this historical checkpoint, the [Pages edition](https://dovvnloading.github.io/Endless-Survival/) packaged the command scene and simulation for desktop browsers, with a launch screen, load/error feedback, browser-local save/load and validated portable watch files. The build used the pinned single-threaded Compatibility template. Foundation CI and Pages deployment passed on revision b1a263f. Actual Chrome interaction passed startup/rendering, movement, surveying, preparation, browser save/reload/load, fullscreen, guide, keyboard toolbar escape and compact desktop layout. Portable-file browser transfer, wider platform coverage and performance acceptance were still open then. See the [historical browser validation record](WEB_VALIDATION.md); the expedition's later portable-file results are recorded in E0.5, and its integration does not automatically replace the public site.

The new **Prepare + rest** action folds a bounded drink/meal/rest sequence into one reviewed commitment. It spends the same time and resources, stops on the same interruptions, and has no repeating or background behavior. The controlled week comparison ends at minute **10,178** with identical physical state, journal, RNG and resources, using **105 manual commitments versus 73 prepared commitments**: 32 fewer, or 30.5%. Both execute the same 63 primitive maintenance actions. This addresses repetitive input while retaining the survival budget; it does not change the dominant safe-refuge strategy or close the human playtest gate.

The core now passes **252 checks**, and the expanded first-week suite makes **10,497 invariant observations** with zero failures. The native integration run passed **71 rendered checks**. The three original policies and their historical evidence remain intact. A focused seven-check render verified the notice wrapping and plain commit label corrected after live review. See [M1 Economy](M1_ECONOMY.md), [routine comparison](../reports/m1-routine-week.json) and [browser build guide](WEB_BUILD.md). These results establish the stated interaction paths; M1's production art, hardware and human-play gates remain open.

## Historical M2 — One human obligation and a connected local ecology

**Dependencies:** M1 sustainable loop, injury/readability and asset acceptance.

Introduce one human with a schedule, needs, remembered commitments and a reason to use the basin. Give the player a meaningful refuge or passage decision whose costs persist. Extend the existing grazer/forage relationship and add one motivated threat only when its behavior can be understood.

Acceptance requires:

- The encounter can unfold without a mandatory linear campaign or a predetermined moral outcome.
- NPC actions advance through the same authoritative clock and survive save/load.
- Trust, supplies and physical danger have concrete causes; “hostile” is not the default personality.
- Animals respond to accessible habitat and resource changes; the player can observe a causal ecological consequence.
- If combat is introduced, evasion remains meaningful, anatomy/contact feedback is reviewed, and violent outcomes change later conditions.
- Deterministic scenarios exercise cooperation, refusal, interruption, injury and absent-player evolution.

## Historical M3 — Persistent connected regions

**Dependencies:** M2 demonstrates valuable off-screen processes; a measured local bottleneck justifies regional work.

Design region identity, chunk persistence, coarse distant updates and catch-up semantics. Introduce a second connected region before calling the world open-ended. Decide which quantities must be conserved and which processes may be approximated when unloaded.

Acceptance requires:

- Leaving and revisiting a region does not duplicate resources, reset damage or invent a different tide history.
- A reference continuous run and an unloaded/catch-up run agree on defined invariants.
- Save migrations and content revisions are exercised with real earlier fixtures.
- Navigation, memory and loading budgets are measured with representative content and worst-case traversal.
- Pressure connectivity and barriers are represented deliberately; a global plane is not mislabeled as hydraulics.

Do not begin with infinite procedural generation. First prove that two places retain history and affect one another.

## Historical M4 — Production vertical slice

**Dependencies:** accepted art benchmark, sustainable survival, meaningful human/ecological consequences and verified regional persistence.

Deliver a cohesive playable slice with reviewed animation/audio, mature consequence presentation, usable settings, robust save recovery and repeated external playtests. Asset provenance, importer reproducibility and performance budgets become enforced production gates.

Acceptance includes:

- A complete session produces different remembered circumstances from different decisions without requiring a linear campaign.
- Visual quality holds in neutral close inspection and motion, not only the opening frame.
- Supported desktop exports pass a defined launch/play/save/restore/exit matrix.
- Long-duration save/load and resource-conservation tests pass; crash-recovery behavior is documented.
- Content settings, localization readiness and accessibility are evaluated with actual users and representative material.
- Production scope and staffing are based on measured throughput and quality, not the quantity of proposed features.

## Current sequencing rules

Resolve a broken fixed-step/action boundary, corrupting save, collision disagreement or unreadable danger before adding content. Resolve a visibly poor focal asset before filling the horizon with more props. Introduce native code, streaming infrastructure, new rendering features or larger data frameworks when an acceptance requirement or profile provides the reason.

Open risks and deferred improvements live in [TECHNICAL_DEBT.md](TECHNICAL_DEBT.md). A changed design contract belongs in [DECISIONS.md](DECISIONS.md); evidence of an observed build or playtest belongs in the validation record.
