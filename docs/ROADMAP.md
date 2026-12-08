# Endless Survival — Roadmap

**Updated:** 2026-12-07. This is an acceptance-driven sequence, not a release-date promise. Finish the dependent gate before multiplying content.

## Status language

- **Implemented:** source exists and its stated behavior has been exercised.
- **Verified:** the named evidence passed on the named environment.
- **In integration:** pieces exist, but the complete player-facing path has not yet been accepted.
- **Open:** planned work or an unmet gate.
- **Provisional:** usable for a stated purpose, with explicit quality limitations; not production approval.

Local tests, remote CI, exported builds and rendered art review are separate evidence. Update this document when those outcomes are actually observed; do not infer one from another.

## M0 — Founding standard and Witness Nine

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

## M1 — Convincing inhabited place and sustainable first week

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

The [live Pages edition](https://dovvnloading.github.io/Endless-Survival/) packages the same scene and simulation for desktop browsers, with a launch screen, load/error feedback, browser-local save/load and validated portable watch files. The build uses the pinned single-threaded Compatibility template. Foundation CI and Pages deployment passed on revision b1a263f. Actual Chrome interaction passed startup/rendering, movement, surveying, preparation, browser save/reload/load, fullscreen, guide, keyboard toolbar escape and compact desktop layout. Portable-file browser transfer, wider platform coverage and performance acceptance remain open. See the [browser validation record](WEB_VALIDATION.md). Native builds remain first-class.

The new **Prepare + rest** action folds a bounded drink/meal/rest sequence into one reviewed commitment. It spends the same time and resources, stops on the same interruptions, and has no repeating or background behavior. The controlled week comparison ends at minute **10,178** with identical physical state, journal, RNG and resources, using **105 manual commitments versus 73 prepared commitments**: 32 fewer, or 30.5%. Both execute the same 63 primitive maintenance actions. This addresses repetitive input while retaining the survival budget; it does not change the dominant safe-refuge strategy or close the human playtest gate.

The core now passes **252 checks**, and the expanded first-week suite makes **10,497 invariant observations** with zero failures. The native integration run passed **71 rendered checks**. The three original policies and their historical evidence remain intact. A focused seven-check render verified the notice wrapping and plain commit label corrected after live review. See [M1 Economy](M1_ECONOMY.md), [routine comparison](../reports/m1-routine-week.json) and [browser build guide](WEB_BUILD.md). These results establish the stated interaction paths; M1's production art, hardware and human-play gates remain open.

## M2 — One human obligation and a connected local ecology

**Dependencies:** M1 sustainable loop, injury/readability and asset acceptance.

Introduce one human with a schedule, needs, remembered commitments and a reason to use the basin. Give the player a meaningful refuge or passage decision whose costs persist. Extend the existing grazer/forage relationship and add one motivated threat only when its behavior can be understood.

Acceptance requires:

- The encounter can unfold without a mandatory linear campaign or a predetermined moral outcome.
- NPC actions advance through the same authoritative clock and survive save/load.
- Trust, supplies and physical danger have concrete causes; “hostile” is not the default personality.
- Animals respond to accessible habitat and resource changes; the player can observe a causal ecological consequence.
- If combat is introduced, evasion remains meaningful, anatomy/contact feedback is reviewed, and violent outcomes change later conditions.
- Deterministic scenarios exercise cooperation, refusal, interruption, injury and absent-player evolution.

## M3 — Persistent connected regions

**Dependencies:** M2 demonstrates valuable off-screen processes; a measured local bottleneck justifies regional work.

Design region identity, chunk persistence, coarse distant updates and catch-up semantics. Introduce a second connected region before calling the world open-ended. Decide which quantities must be conserved and which processes may be approximated when unloaded.

Acceptance requires:

- Leaving and revisiting a region does not duplicate resources, reset damage or invent a different tide history.
- A reference continuous run and an unloaded/catch-up run agree on defined invariants.
- Save migrations and content revisions are exercised with real earlier fixtures.
- Navigation, memory and loading budgets are measured with representative content and worst-case traversal.
- Pressure connectivity and barriers are represented deliberately; a global plane is not mislabeled as hydraulics.

Do not begin with infinite procedural generation. First prove that two places retain history and affect one another.

## M4 — Production vertical slice

**Dependencies:** accepted art benchmark, sustainable survival, meaningful human/ecological consequences and verified regional persistence.

Deliver a cohesive playable slice with reviewed animation/audio, mature consequence presentation, usable settings, robust save recovery and repeated external playtests. Asset provenance, importer reproducibility and performance budgets become enforced production gates.

Acceptance includes:

- A complete session produces different remembered circumstances from different decisions without requiring a linear campaign.
- Visual quality holds in neutral close inspection and motion, not only the opening frame.
- Supported desktop exports pass a defined launch/play/save/restore/exit matrix.
- Long-duration save/load and resource-conservation tests pass; crash-recovery behavior is documented.
- Content settings, localization readiness and accessibility are evaluated with actual users and representative material.
- Production scope and staffing are based on measured throughput and quality, not the quantity of proposed features.

## Sequencing rules

Resolve a broken command boundary, corrupting save or unreadable danger before adding content. Resolve a visibly poor focal asset before filling the horizon with more props. Introduce native code, streaming infrastructure, new rendering features or larger data frameworks when an acceptance requirement or profile provides the reason.

Open risks and deferred improvements live in [TECHNICAL_DEBT.md](TECHNICAL_DEBT.md). A changed design contract belongs in [DECISIONS.md](DECISIONS.md); evidence of an observed build or playtest belongs in the validation record.
