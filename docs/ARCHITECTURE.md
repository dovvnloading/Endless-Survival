# Endless Survival — Architecture

**Updated:** 2026-12-08. **Current runtime:** the real-time Rill Basin expedition. The owner's exploration direction supersedes the former preview/commit product model. The retained command simulation remains shared rule code and an explicit historical test target.

**Authority:** [development contract](../AGENTS.md), [open-world production plan and coordinate plot](OPEN_WORLD_PRODUCTION_PLAN.md), [game bible](GAME_BIBLE.md), [art bible](ART_BIBLE.md), [decision log](DECISIONS.md). [Validation](VALIDATION.md) records observed results; implemented source does not imply every platform, art or hardware gate has passed.

## 1. Technical position

Godot **4.5.1 Standard**, typed GDScript and explicit pure-data services remain the baseline. `scenes/main.tscn` now composes `src/expedition_main.gd`. The default experience uses direct movement, a perspective follow/orbit camera and work that progresses while the world continues. There is no Enter-to-commit step. `scenes/legacy_benchmark.tscn` selects the older command model explicitly for historical rendering and regression work.

The implementation covers one **1,536 × 1,536 m authored region**, from −768 m to +768 m in X/Z: nine times the area of the preceding 512 m expedition. Its five districts contain 20 work/discovery sites and 24 authored trail segments. Four repairable waystations, finite field caches, eight observation sites and a return-to-mast report make the added country consequential. This is still one bounded persistent region. Character craft, interior play, human inhabitants and broader ecology require further production; region size alone establishes none of their quality gates.

The engine is pinned intentionally, not presented as the latest release. Upgrades require resource imports, replay/save review and actual renderer comparisons. No equivalent Unreal or Unity scene has been benchmarked; retaining Godot is a project-fit decision rather than a comparative performance claim. See [ADR-001](DECISIONS.md#adr-001-native-godot-foundation).

| Renderer tier | Role | Acceptance boundary |
| --- | --- | --- |
| Compatibility / OpenGL | Default accessible desktop reference | Name the actual device and inspect the frames; software OpenGL cannot certify target-GPU throughput. |
| Forward+ | Intended advanced desktop art tier | Conditional SSAO, glow and volumetric fog exist in presentation. Hardware image/performance acceptance remains separate. |
| Web / WebGL 2 Compatibility | Pinned single-threaded export of the same expedition | Export integrity, actual browser interaction, storage, visibility/focus and device coverage require separate evidence. |
| Headless | Core, clock, geography, composition, import and pack gates | Does not prove image quality, audio quality or GPU frame time. |

The official [Godot renderer overview](https://docs.godotengine.org/en/4.5/tutorials/rendering/renderers.html) describes backend differences. The project must assess its own materials and effects on each claimed tier.

## 2. Module ownership and dependency direction

| Module | Responsibility | Excluded authority |
| --- | --- | --- |
| `src/application/fixed_step_clock.gd` | Convert active frame time into bounded 50 ms step delivery and interpolation alpha | No scene, OS clock or gameplay state |
| `src/simulation/expedition.gd` | Integer fine position, movement, jobs, stamina/wetness, discoveries, completed-minute effects and authoritative time | No input APIs, camera, filesystem or scene objects |
| `src/simulation/weather.gd` | Pure seeded weather-front sample from elapsed game time | No frame-time randomness or second saved clock |
| `src/simulation/simulation.gd` | Shared physiology, finite completion effects, ecology and historical command semantics | Does not dispatch synchronous turns for expedition play |
| `src/simulation/provisioning.gd` | Shared requirements, start spending, completion transfers, catchment and harvest accounting | No scene state or independent weather stream |
| `src/simulation/fieldwork.gd` | Finite field cache quotes/transfers, waystation restoration and cisterns, observations and report obligations | No independent clock, scene residency or inventory outside the existing player bag |
| `src/content/expedition_atlas.gd` | Immutable district/site IDs, trail graph, starting field stocks and repair requirements | No saved progress or runtime object ownership |
| `src/content/expedition_world.gd` | Region terrain, one-metre triangle surface, shared structure parts, solids, swept traversal and exact segment depth | No live player state or renderer-owned collision truth |
| `src/content/expedition_world_v1.gd` | Frozen original region contract used to validate genuine schema-3 positions, discoveries and work | Never widens old-save acceptance to the new region bounds |
| `src/content/world_definition.gd`, `pathfinder.gd` | Founding terrain/rule constants and historical A* contract; shared tide and provisioning constants | Not the expedition's continuous movement authority |
| `src/persistence/expedition_store.gd` | Strict schema-4 envelope, explicit validated schema-3 migration, integrity and staging replacement | No gameplay tuning, missing-field defaults or partial live-state edits |
| `src/persistence/save_store.gd` | Historical schema-1/2 validation and narrow historical migration | Never silently upgrades an old watch into an expedition |
| `src/presentation/expedition_terrain.gd` | Bounded 64 m mesh residency, local water surfaces, material state, moving horizon and fixed distant landscape | Does not unload or recreate simulation history |
| `src/presentation/expedition_view.gd` and expedition shaders | Asset/actor projection, solar lighting, sky, rain, wind and wet surfaces | No authoritative movement, weather outcomes or resource mutation |
| `src/presentation/graphics_quality.gd` | Session-only 3D scale, antialiasing, shadow-map size and sun-shadow presets applied through the paused UI | No simulation, save, collision, scenery-density or clock-policy changes |
| `src/presentation/expedition_landmarks.gd` | Shared-geometry field structures and saved-state roof, seal, tally, lamp and water-level projection | Visibility changes never repair a camp, refill a cache or record an observation |
| `src/presentation/expedition_camera.gd` | Perspective follow/orbit/zoom and terrain/solid clearance | Camera transform cannot move the player or spend time |
| `src/presentation/expedition_hud.gd`, `field_map.gd`, `audio_controller.gd` | Context, action requests, progress, conditions, navigation and feedback | No duplicate requirement or survival rule enforcement |
| `src/presentation/web_bridge.gd` | Five allowlisted browser requests and read-only summaries | No arbitrary gameplay commands or raw state-edit bridge |
| `src/expedition_main.gd` | Composition, input/lifecycle orchestration, fixed-step delivery, save/load and view projection | No second survival engine or direct gameplay state editing |

Core objects extend `RefCounted` and use explicit preload dependencies. `Expedition` subclasses the historical simulation to reuse the rule layer. Two physiology hooks supply continuous shelter/weather context; an optional precipitation argument supplies the shared provisioning updater. Calls without those overrides retain historical behavior. `Expedition.dispatch()` deliberately rejects, making an accidental return to synchronous command advancement visible.

Presentation reads snapshots/state and requests actions. Tests may construct fixtures to isolate a boundary; those fixtures are not a second runtime mutation interface. The native scene, exported pack and browser export all use the same default composition root.

## 3. Authoritative data and units

One world unit equals one metre; Y is up and north is −Z. The expedition stores X/Z in integer millimetres. Its two-metre player cell is a checked projection used by retained shared rules, not the movement grid. Height is sampled from the same piecewise triangle field used by nearby terrain rendering. The field uses floating-point math under a pinned engine/content revision; cross-engine or cross-architecture bit-exact generation is not promised.

| State section | Persisted data |
| --- | --- |
| Root | Seed, gameplay RNG, elapsed whole minute, accepted action-start counter, player/world state and bounded journal |
| Player | Projected cell, health, warmth, hydration, nutrition, fatigue, stress, bleeding, finite inventory and life state |
| World | Tide in millimetres, depleted/surveyed flags, finite vegetation stores, catchment/cistern state and two identified grazers |
| Exploration position/time | `x_mm`, `z_mm`, `tick` in 0…39, and heading in millidegrees |
| Exploration conditions | Stamina, sprint-recovery latch, clothing wetness and regional ground wetness, each bounded as appropriate |
| Exploration pending consequences | Maximum traversed depth, moving/sheltered/rest tick counts and accumulated rain units in the unfinished minute |
| Exploration history/work | Unique discovered site IDs and either no job or one fully specified active job |
| Fieldwork | Per-camp repair/water/rain-progress state, per-cache remaining inventory, eight observation flags and the filed-report flag |
| Journal | At most 32 timestamped entries using known kinds and bounded text |

The root field named `turn` is retained for the accepted action-start count. It does not gate time or represent a player turn. Schemas 3 and 4 deliberately permit this counter to exceed whole elapsed minutes: a valid action may begin at minute zero, and cancelled actions still began.

An active schema-4 job contains exactly `kind`, `duration_ticks`, `elapsed_ticks`, `started_tick`, `transfer_count`, `site_id` and `quoted_items`. `transfer_count` is nonzero only for a quoted cistern transfer. `site_id` binds fixed work to its physical anchor; portable drinking, eating and treatment use an empty ID. `quoted_items` records the exact finite cache transfer accepted at the start and is empty for other tasks. The invariant `started_tick + elapsed_ticks == minute * 40 + tick` prevents a loaded job from claiming progress disconnected from saved time. A live job cannot already have reached its completion duration.

`fieldwork.camps[id]` contains `repaired`, `water` and `catchment_progress`; `fieldwork.caches[id]` contains the remaining counts of the site's original inventory keys. Caches are not Boolean claims because water that exceeds carrying capacity remains at its source. `fieldwork.surveys[id]` and `fieldwork.report_filed` are Boolean obligations. They remain separate from entering a discovery radius: visiting a marker does not complete its work.

The player capsule has a 350 mm radius. `can_step` checks local segments against continuous ground, authored/scattered solid footprints, slope and water depth. Maximum accepted local request length is two metres; ordinary walk/sprint steps are much shorter. `maximum_depth_mm` evaluates endpoints and triangle-boundary crossings, so minute exposure includes the deepest actual accepted segment, including wall-slide segments. Loading on a dry bank cannot erase an earlier wet crossing.

## 4. Fixed time, direct movement and work

### Application clock and lifecycle

`FixedStepClock.consume(delta)` emits at most ten 50 ms steps and an interpolation alpha. A negative/nonfinite delta or delta greater than **0.5 seconds** discards its remainder and requests a pause. The composition root also observes an OS frame gap greater than **500 ms**, which catches stalls that a clamped engine delta could hide. That wall-clock observation controls pause policy only; it never becomes elapsed survival time.

At 20 ticks per active real second and 40 ticks per world minute, a world day takes **48 active real minutes**, and the 240-minute pressure cycle takes **eight active real minutes**. Pause, map, journal, guide and focus loss stop authoritative stepping and clear held movement. Resume resets frame remainder and held input, so time spent away is not simulated afterward. The nearby work panel remains live; the world continues while that panel is open.

### Public expedition interface

```gdscript
const Expedition = preload("res://src/simulation/expedition.gd")
var expedition = Expedition.new()
expedition.new_game(81733)

# Application delivers this once per accepted fixed tick, not once per render frame.
var result = expedition.step(Vector2(1.0, 0.0), false)

var quote = expedition.preview_action("drink")
if quote.ok:
    expedition.start_action("drink")
# The drink now progresses through later fixed ticks; it does not advance time here.
```

`position_m()` projects authoritative position onto shared ground. `clock_minutes()` returns elapsed fractional world minutes. `weather()` derives the current seeded conditions. `snapshot()` deep-copies all authoritative state. `nearest_site()` returns the nearest site's identity, description, distance, current primary action, offered action kinds, status and actual reachable-work flag. Core work validity rechecks physical reach and obstruction. Ordinary work uses 3.2 m; rest, cooking and drawing at a remote waystation require the actual 3.0 m roof-protected radius.

`preview_action(kind, requested_duration=0, requested_site="")` is read-only and exposes world-minute duration, tick duration, active real seconds, site binding, label, costs, outcomes and risk. An omitted site resolves from physical context; a supplied site never bypasses reach or action availability. `start_action(kind, requested_duration=0, site_id="")` revalidates, spends starting supplies once and records the task without jumping time. `job_progress()` reports the current fraction. `cancel_action()` keeps elapsed consequences and already-spent supplies. `action_allows_movement(kind)` permits carried drinking/eating to continue during walking; their input uses walking speed even when sprint is held. Movement cancels other work before traversal. Explicit cancellation and hazards retain the same spending and completion rules.

`available_actions()` returns context actions and their actual quotes. `site_status(id)` supplies discovery, repair, remaining cache/cistern and observation text to presentation. `exploration_objectives()` derives nine obligations—four restored waystations, four outer observations and the report—and recommends an unfinished destination or a cache that can supply missing repair materials. Recommendations and direct-distance waypoints are navigation aids, not a pathfinding or safety guarantee. Their derivation never changes saved state.

`step(direction, sprint)` clamps direction length, advances authoritative state and returns movement, completion/interruption and new-event information. Walking is 3.6 m/s, sprinting 5.7 m/s before water constraints, with stamina cost and recovery. Direct traversal uses the shared swept surface and stable axis ordering for sliding. Its result is final before rendering interpolates the character.

### Work and minute consequences

Primitive work durations retain the finite economy: survey 10 world minutes, salvage 20, forage 15, roof repair 45, draw water 5, root harvest 20, cook 15, eat 4, drink 2 and bandage 5. Rest accepts 30, 120 or 360 world minutes. The historical `prepare_watch` batch and synchronous movement/wait commands are not expedition actions.

| Field action | World minutes / active seconds | Completion and conservation contract |
| --- | --- | --- |
| Recover field supplies | 8 / 16 | Transfer the saved quote from that finite cache; carry at most six water and leave excess at the source. |
| Restore waystation | 30 / 60 | Spend one fitting (`scrap`) and two reed bundles once; unlock that roof, hearth and cistern. |
| Record observation | 10 / 20 | Set the specific site's flag once and apply its one-time stress relief. |
| File basin report | 12 / 24 | At Witness Nine's mast, require all four repaired camps and four outer observations; record completion once. |

Each waystation begins unrepaired with three sealed clean water, a six-water capacity and no rain progress. Restoration makes that reserve available; it does not mint water. The seven finite caches comprise four outer reserves and stores at North Relay, White Saltmarsh and Old Quarry. The original four outlying landmarks also offer observations, but the final report requires the four more distant district observations. Finishing the report leaves exploration and restored infrastructure available.

Dressings, drinks, meals and cooking inputs are spent when work starts. Repair materials, harvest stock and a quoted water transfer are consumed on completion. Rewards appear once after the final tick only if the work remains valid. Flooding and death are checked before completion. A cancelled or interrupted task never refunds elapsed time or rewards unfinished work.

Every completed minute updates the tide, physiology, rainfall collection and ecology. The unfinished minute's activity and exposure remain saved. Needs/recovery are **conservative whole-minute rules**: any movement charges movement physiology; protected rest recovery requires a complete resting minute. Starting a 30-minute rest between minute boundaries therefore earns 29 whole recovery updates while still taking exactly 30 world minutes. This bounded quantization is documented and tested; it is not precise continuous physiology.

Rest can interrupt when hydration or nutrition crosses its urgent threshold. Critical injury interrupts hazardous work; dry, sheltered, stable recovery can continue. Conditions and body quantities remain normalized game units, not medical measurements.

## 5. World evolution and presentation

`Weather.sample(elapsed_minutes, seed)` blends seeded **120-world-minute fronts** across clear, overcast, rain, squall and mist profiles. It returns precipitation, cloud cover, fog density, wind speed/direction and temperature. Temperature also follows the local daily cycle. The profile label switches with the dominant blend; actual interpolated precipitation is authoritative even during a transition.

Completed-interval rain wets exposed clothing and the regional ground. Shelter protects/dries clothing. Wetness, wind and cold affect cooling. A repaired collector uses the same rainfall observation, with the existing finite capacity and 90 rainy-minute unit rate; weak precipitation below the explicit collection threshold does not fill it. Dry ground gradually loses stored dampness after rain passes. These are shared game rules and visual responses, not a physical climate model.

All restored waystations collect rain through the same completed-minute update even while the player is elsewhere in the basin. A full cistern clears partial collection progress instead of retaining hidden overflow. Unrepaired camps collect nothing. This is a bounded update over four saved sites in the active region, not offline progression or an unloaded-region scheduler.

The opening local clock remains 16:10. Sun/moon direction, sky/cloud presentation, ambient light, fog and the refuge lamp derive from elapsed time and conditions. Cosmetic cloud, foliage, water and rain motion can use rendering time without affecting survival. The existing triangular pressure tide remains a single plane approximation. There is no connected hydraulic solve, seasons, lightning hazard, full shelter-volume model or offline weather simulation.

The two existing grazers retain a 15-world-minute coarse ecology cadence and finite reserves. Their current motion is not production locomotion. Root/reed replenishment retains the documented accessible-stock approximation. Additional human inhabitants and a richer regional ecology remain production work.

### Render residency and collision agreement

Terrain uses 64 m chunks in a bounded 5 × 5 ring. The inner 3 × 3 uses one-metre mesh spacing; the outer ring uses four-metre spacing. The initial ring is built before play. On crossings, coarse coverage exists before detail replaces it; refinement is queued. A distant restore ensures the player's destination has the collision-matching detailed surface immediately. A separate horizon uses 16 m samples in a bounded moving set of at most 144 coarse tiles; overlapping tiles are reused on movement. Horizon geometry remains visual context rather than extra traversable country.

The atlas defines the central basin and Ash Uplands, Glasswash, Reed Sea and Basalt Reach. Districts are contiguous geography, not scene transitions. The previous ±256 m terrain and original fixed solids remain intact. New terrain blends beyond that boundary; new field structures sit in the outer country. Trail clearances may remove old scatter but cannot add a new obstacle to a formerly valid saved position. The expanded world derives old scenery from the frozen v1 definition before applying current clearances.

Solid scenery placement and field structure parts come from the same content definitions used by traversal. Camp walls, posts and work anchors therefore have a common source with their visible construction. The landmark view shows the saved repair, cache and observation state with roof bays, seal/provision meshes, tally markers, lamps and water gauges. It reuses the existing imported GLBs' embedded textures; source PNGs remain outside the runtime import path. Scene lifetime cannot reset depleted cargo, wetness, discoveries or infrastructure. Rendering chunks are not simulation regions: this build has one persistent region, and no unloaded-region catch-up scheduler. Native and browser performance require actual profiling despite bounded residency.

The field atlas draws the same terrain and route data, with a filtered destination catalog, current saved conditions, zoom/pan and waypoint intent signals. Authored condition descriptions are labeled as original chart notes so they do not masquerade as live repair or cache state. Selecting a destination changes navigation aids only. The map, journal and guide pause the clock; the nearby-work panel still runs live and displays the core's current costs and validity.

The camera uses a 72° field of view, 7 m default distance, 0.24 rad elevation, 1.2 m focus height and 1,400 m far plane. Terrain clearance remains a sweep through the shared geometry. A fixed backdrop at 64 m spacing covers ±2,304 m with 5,329 vertices and 10,368 triangles. It samples the existing height field once, casts no shadows, and is clipped around the complete moving 16 m horizon. A separate seam strip joins their exact edge heights with at most 832 triangles; only that strip and the exclusion bounds change on a chunk crossing. The distant shader keeps clipping separate from nearby ground shading. Playable bounds and collision remain ±768 m. Survey structures are visible to 1,250 m; other field structures retain 360 m visibility.

Graphics settings remain outside the saved expedition. `Graphics.apply()` sets viewport resolution, antialiasing and the configured shadow atlas; `ExpeditionView` applies each preset's `sun_shadows` flag to the light. Minimum disables sun shadows, and the other three presets restore them. Startup selects Quality before light creation, so the view applies the flag both during initialization and later selection. Sun range, splits, bias and depth precision remain unchanged. View metrics and the browser's read-only `sun_shadows_enabled` field read the actual light property. Selecting graphics still uses the ordinary pause/input boundary.

### Exploration interface and browser delivery

The HUD uses compact edge instruments, contextual central feedback and supply buttons that request the same public actions as 1/2/3. Action quotes remain simulation-owned. The nearby-work sidebar keeps stepping active. Map, journal, guide and pause use a dimmed modal backdrop, hide the ordinary HUD and fit within the current desktop window; their clock policy is unchanged. The atlas projects player heading as well as position and waypoint.

The browser shell gives the canvas the play area and exposes session controls during pause or keyboard navigation. The exporter records the full source commit, dirty-worktree flag, exploration runtime mode and payload SHA-256/size in `build-info.json`; the shell exposes the revision and a visible modified-build label when needed. Its `mainPack` points to `game-<first 12 SHA-256 characters>.pck`, so changed game content has a different browser URL. Exported source identity and payload validation make the delivered runtime inspectable. The bridge still accepts only save/load/export/import/help; no new gameplay mutation path is introduced. Publishing remains an explicit revision-bound action, followed by inspection of the actual public page and runtime. The observed historical-command/live-site mismatch and current publication result belong in [release validation](REALTIME_RELEASE_VALIDATION.md), not an assumption from a merged commit.

## 6. Persistence and compatibility

The expedition writes **schema 4**, content identity **`rill-basin-expedition-v2`**, to **`user://rill-expedition.json`**. The historical store retains its separate `user://sounding-watch.json` slot and schema-1/2 rules. Those turn-based watches deliberately reject in the expedition because they contain no fine position, tick phase or active-job semantics and describe different geography. Missing current fields are not filled with defaults.

`encode(snapshot)` validates before constructing an envelope. `decode(text)` checks the 256 KiB limit, exact known keys, types, integer ranges, identity, canonical SHA-256 integrity, valid life state, position/cell agreement, solids, tide/time consistency, unique wildlife/discoveries, finite stores, bounded journal and job obligations. JSON numeric coordinates are validated and converted before integer-array solid membership; float parsing cannot bypass a blocked-cell rule.

Schema-4 validation also requires every known camp, cache and observation, exact original cache item keys, and bounded remaining quantities. Unrepaired camps must retain their sealed initial water and zero catchment progress; full cisterns cannot hide partial rain credit. A filed report requires all eight prerequisite flags. Active work must have the correct physical site, exact duration, unmet completion obligation and valid finite transfer. Scalar cache-quote keys and counts validate before normalization; malformed nested item payloads never enter the normalizer as trusted inventory.

**Schema-3 migration is narrow and explicit.** First validate the old content identity and complete original state against `expedition_world_v1.gd`, including its ±256 m bounds, original solid/scatter rules, discoveries and legacy action set. Check that original normalized state's digest before changing any fields. Then preserve position, history, resources, RNG, time, exposure and active work; add only the new initial fieldwork section and the active job's explicit site/empty cache quote. Revalidate the entire schema-4 candidate against the expanded content before replacement. No teleport, retroactive rain, replacement supplies or restarted work is allowed. An incompatible candidate rejects rather than silently relocating the player. Committed mid-drink and mid-cook fixtures were encoded by the unmodified schema-3 implementation and protect already-spent start costs across this migration.

`restore_text` replaces state once after the entire candidate passes. Invalid text leaves the current expedition and its active job unchanged. `load_into` performs the capped file read and delegates to that same boundary. `save` writes a sibling staging file, flushes/closes, validates the written bytes, then renames over the destination. Failed validation or replacement retains the previous save. The digest detects accidental corruption; it is not authentication or anti-cheat. Concurrent writers, backups and power-loss guarantees remain unclaimed.

Browser `save`, `load`, `export`, `import` and `help` remain the bridge's complete request allowlist. Portable export uses the same encoder; imports use the expedition restore boundary. After valid load, the composition root resets only transient input, frame remainder and presentation interpolation. Exporting or headless decoding does not prove browser storage durability, download dialogs or focus handling.

## 7. Content and asset pipeline

`tools/generate_assets.py` remains the editable deterministic Blender source for the original GLBs, material maps and limited animation; Blender 4.3.2 is the recorded source baseline. Runtime assets are committed and do not require Blender to play. `assets/manifest.json`, `ASSET_LICENSE.md` and `THIRD_PARTY.md` retain provenance and rights. No asset becomes production-approved because its hash, import or shader compiles.

The expedition adds regional terrain/scenery projection and original procedural shaders around those assets. Close perspective review makes the provisional anatomy, work motion and repeated environment forms more apparent, and those remain explicit art tasks. The [art bible](ART_BIBLE.md) requires motion, neutral-material and multiple-weather inspection, not only an attractive wide view.

## 8. Validation and budgets

| Gate | Evidence it can establish | Evidence it cannot establish |
| --- | --- | --- |
| `tests/expedition_tests.gd` | Fixed-step replay, normalized movement, task timing/cancellation, weather/exposure, finite resources and strict midtask/subminute persistence | Human engagement, visual realism or graphics performance |
| `tests/expedition_clock_tests.gd` | Actual frame partition, step caps and stall/reset policy | Browser focus events by themselves |
| `tests/expedition_environment_tests.gd` | Shared terrain/collision, authored-route journeys, exposure sampling and residency structure | Inspected visual seams or camera composition without rendering |
| `tests/expedition_fieldwork_tests.gd` | Finite cache/cistern transfers, repair/observation/report timing, interruptions, exact site obligations and authentic schema-3 continuation | Travel feasibility: its explicit position fixtures isolate work and save rules |
| `tests/expedition_atlas_tests.gd` | Expanded route/structure geography, shared surfaces, current/legacy compatibility and bounded residency | A survivable resource policy or human route comprehension by itself |
| `tests/expedition_terrain_seam_tests.gd` | Actual mesh ray/triangle closure across fine/coarse edges with finite seam budget | Visual acceptance without inspecting the native frames |
| `tests/expedition_scenery_tests.gd` | Deterministic outer prop distribution, cache regeneration and original placement/footprint compatibility | Naturalistic ecology or art direction by statistical distribution alone |
| `tests/expedition_journey.gd` | A complete four-district public-action policy from new game through report filing, with actual walking, finite supplies, camp recovery and save continuation | Human engagement, all possible routes/seeds, browser play or rendering performance |
| `tests/expedition_integration.gd` | Default composition; injected control/lifecycle behavior; atlas catalog/keyboard/gestures; immutable map actions; work-to-objective UI updates | Actual GPU frames or platform mouse/focus acceptance when run headless |
| `tools/render_expedition.py` / `tests/expedition_render.gd` | Actual native frames and direct-input integration, with recorded renderer/device and opening/dusk/night/rain/ridge/map captures | Production art approval, human playtest or target-GPU performance by implication |
| `tools/render_atlas.py` / `tests/expedition_atlas_render.gd` | Expanded district, structure/state and atlas frames on a recorded native renderer | Collision/resource correctness or acceptance on an unavailable device |
| Historical `test_runner.gd`, `first_week.gd`, `benchmark.gd` | Retained rule/save/economy regressions and their explicitly named CPU workload | Real-time play balance, current rendering or a finished open world |
| `tools/validate.py` | Imports, assets, current/historical suites, pack export and isolated packed startup | Published build success or platform acceptance not actually exercised |
| `tools/export_web.py` plus browser review | Export integrity followed by observed WebGL play, input and persistence | Native/Forward+ parity or untested browsers/devices |

`tools/render_smoke.py` is the historical benchmark harness. It cannot pass the new runtime's presentation gate. Latest local evidence lives in `reports/local/`; retained milestones and the [validation record](VALIDATION.md) identify accepted checkpoints. Counts and timings belong to their observed revisions.

The art target remains 1080p at p95 frame time below 16.7 ms on a named desktop reference machine, with memory and scene counts. This is a target until measured. Historical command-dispatch CPU timing and software-rendered smoke timing are different workloads and must remain separately labeled. Godot's [command-line workflow](https://docs.godotengine.org/en/4.5/tutorials/editor/command_line_tutorial.html) and [Linux export guidance](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_linux.html) define the relevant tooling; actual project outcomes need evidence.

## 9. Growth after the regional foundation

The [production plan](OPEN_WORLD_PRODUCTION_PLAN.md) plots the current places, routes, dependencies and AAA quality gates. Next work should improve complete journeys: distinctive destination content, refined movement/contact, an enterable refuge, readable exposure and useful forecast decisions. Target-hardware profiling determines whether mesh generation, material cost, instancing or native code needs attention.

A later second region needs explicit identity, persistent local state, conserved resources and tested unloaded/catch-up behavior. The present render ring does not provide that simulation system. Human schedules, obligations, ecology and combat should enter through the same authoritative clock and validated persistence, with a concrete playable purpose before a large framework or catalogue is introduced.

## Historical command architecture — M0/M1 reference only

The following archived contracts explain the retained founding simulation, test policies and schema-1/2 fixtures. They do not describe default expedition play and do not override the real-time sections above. In particular, free planning, synchronous `dispatch`, the small logical grid, authored binary rain and the old save slot are historical behavior.

### Historical command and time contract


```gdscript
const Simulation = preload("res://src/simulation/simulation.gd")
var simulation = Simulation.new()
simulation.new_game(81733)

var command = {"type": "move", "target": [1, -1]}
var preview = simulation.preview(command)
if preview.ok:
    var result = simulation.dispatch(command)
```

`preview()` is read-only and returns `ok`, `reason`, `duration`, `path`, `risk` and `action_label`. Relevant work also returns `cost_text` and `outcome_text`; water drawing quotes a `transfer_count`. Repeated previews cannot consume RNG, journal entries, inventory or minutes. Invalid dispatches return `elapsed=0` and preserve the complete state. `snapshot()` returns a deep copy.

`dispatch()` returns `ok`, `reason`, `elapsed`, `interrupted` and newly generated `events`. A valid action that is interrupted still has `ok=true`: its intent was accepted and some consequences happened. Presentation must distinguish rejection from partial completion.

Action costs are implemented in the core: survey 10 minutes, salvage 20, forage 15, roof repair 45, water drawing 5, root harvesting 20, cooking 15, eating 4, bandage 5 and drink 2. Shelter rest accepts 30, 120 or 360 minutes; omitted duration remains 30. Waiting accepts 15, 30 or 60 minutes. Movement costs depend on an A* path, uphill effort and whole-minute rounding, at an approximate baseline of 12 metres per minute. Route planning is the unit of intent; deliberately splitting a journey into many commands introduces rounding costs.

#### Bounded preparation sequence

`{"type":"prepare_watch","duration":360}` requests one shelter routine ending with the selected rest. The allowed requested durations are 30, 120 and 360 minutes, with 30 as the default. `Provisioning.plan_watch` quotes the minimum zero to two carried drinks and zero or one prepared ration needed to finish with hydration and nutrition at least 180. It accounts for consumption time, clamps and the absolute-minute nutrition schedule. This target does not promise full reserves or satisfy every healing condition.

The fixed order is drinks, meal, rest. Preview validates location, duration and the complete carried-supply requirement before any execution. It allocates new step dictionaries and leaves state, RNG and time untouched. Missing supplies reject the whole intent; ordinary rest remains a separate available command. The routine does not draw cistern water, cook, harvest, treat wounds or schedule another watch.

| Additional preview field | Meaning |
| --- | --- |
| `steps` | Ordered ordinary commands to execute if accepted. |
| `rest_duration` | Requested rest minutes, excluding preparation. |
| `duration` | Total quoted minutes, including each two-minute drink and four-minute meal; maximum 368. |
| `water_cost`, `ration_cost` | Finite carried items required by the complete quote. |
| `projected_hydration`, `projected_nutrition` | Ending reserves conditional on completing every step. |

Dispatch recomputes the quote and passes each step through ordinary primitive dispatch. Each item is spent only when its own step starts. Completed effects and elapsed consequences remain if a later step interrupts or ends the watch; no subsequent step runs or spends an item. Minute update order, world evolution, journal events and RNG therefore match manually committing the same sequence. The outer result folds the accepted-intent counter into one turn and aggregates elapsed time/events. It adds `steps_started`, `steps_completed` and `step_results`, where each begun step records its command, elapsed minutes and interruption flag.

The sequence resolves synchronously at the same command boundary as existing actions. There is no saved in-progress routine, resumable job or background survival loop. Automatic minute-level interruption remains active. No state field, save schema or geographic content change is required. The paired week test compares complete physical state, journal and RNG while excluding only the accepted-intent counter; see [ADR-015](DECISIONS.md#adr-015-bounded-preparation-reuses-the-existing-minute-contract).

#### Minute update order

For each minute of an accepted action:

1. Increment elapsed world time and evaluate the pressure tide.
2. For a movement command, advance adjacent route cells within that minute's effort budget. Recheck each cell against the new brine level before entering it.
3. Apply exposure, hydration, nutrition, fatigue, stress, injury and life-state consequences.
4. Advance scheduled ecology, catchment, harvest-stock and pressure-cycle events.
5. Test interruption and death. Stop at that minute if required.

For movement, exposure uses the **maximum brine depth encountered during that minute**, including the starting cell and every traversed cell. This conservative approximation prevents crossing deep water for free merely because a grouped movement finishes on a dry bank. It can charge a full minute of exposure for a shorter wet crossing; finer exposure integration is an explicit future design choice, not an undocumented physics assumption.

Stationary actions interrupt above 0.18 m local brine depth. Abrasive exposure above 0.25 m adds bleeding; depth above 0.42 m blocks ordinary routes and causes severe exposure damage. A newly flooded starting cell may still attempt an escape route if a neighboring safe route exists. Health below the severe-injury threshold interrupts long work; death interrupts at the actual fatal minute.

Dressings, carried drinks, meals, cooking roots and cooking fuel are spent when their action begins. Repair components and harvest stock are spent on completion. Water drawing transfers the amount quoted at dispatch, up to three stored measures and the six-water draw allowance; rain arriving during the job does not change that quote. Completion effects are granted only if the action finishes. Interrupted salvage does not grant cargo; interrupted treatment does not retroactively remove elapsed blood loss; an interrupted drink does not restore hydration. A partial movement keeps the last reached cell. No interrupted command rewinds world time.

Rest interrupts when hydration or nutrition crosses below 120 during that command. Beginning another rest already below the threshold does not retrigger that crossing; the warning remains visible and physiological damage continues. Below 150 health, dangerous work still interrupts, but stable sheltered rest can continue on dry ground without bleeding or health loss during the completed minute. Critical bleeding or continuing damage interrupts rest. This exception closes a repeated one-minute recovery trap; aggregate health and slow conditional healing remain a foundation, not a completed medical system.


### Historical persistence and compatibility


Save version **2**, current content revision **`sounding-basin-v2`**, consists of an envelope containing `version`, `content_id`, `sha256` and the complete state. The digest is calculated from sorted-key canonical JSON after numeric normalization. It detects accidental corruption; it is not encryption, a signature or an anti-cheat boundary. Provisioning adds schema fields but does not change the current terrain, navigation or POI footprint, so content identity remains v2.

Loading is transactional at the application boundary:

1. Check the on-disk size before reading; reject more than 256 KiB. The string decoder applies the same byte limit before JSON parsing.
2. Validate the complete envelope, exact schema keys, types, integer ranges, cell bounds, structural exclusions, unique wildlife identities and journal ordering.
3. Require valid seed/RNG ranges, actual boolean flags, life state consistent with health, `turn <= minute`, and `brine_mm == water_at(minute)`.
4. Require the known content revision and schema 1 or 2; normalize JSON numbers to integers and verify the original version's canonical digest. Schema 2 additionally validates finite cistern/root capacity and rejects collection progress in a broken or full catchment.
5. For a valid schema-1/content-v2 watch only, deep-copy the state, install explicit provisioning defaults and validate the complete schema-2 result. Existing fields are preserved; no retroactive rain or food is credited.
6. Replace the live state only after all checks pass.

Writing uses a sibling `.tmp` file, flushes and closes it, reads it back through the decoder, then renames it over the destination. Validation or staging-write failure leaves the previous save intact. A failed rename reports an error rather than deleting the destination first. This is a single-process save foundation; durable power-loss guarantees, concurrent writers, slot management, backups and a general migration framework remain separate work.

Unknown/future versions and other content revisions **reject deliberately**. The narrow historical migration is protected by a real schema-1 fixture and continuation tests. It initializes nutrition 800, raw roots 0, broken roof, cistern water 2, collection progress 0 and accessible root stock 1. A later schema or content change must add and test its own migration or explicitly declare the break in the decision log and release notes.

#### Portable watch transfer

`SaveStore.restore_text(simulation, text)` is the common live-state replacement boundary. It decodes and validates the entire text, including the size limit, content identity, exact schema and digest, before assigning a deep copy of the accepted state. It returns `ok`, `reason` and `migrated_from`. A failed restore leaves the full current watch unchanged; valid schema-1 text follows the same narrow migration as a native file. `load_into` performs its capped file read, delegates to this helper and adds the source path on success. Portable export calls `encode(snapshot())`, so there is one format and one validation policy.

The browser page receives a read-only summary from presentation. Its bridge accepts only `save`, `load`, `export`, `import` and `help`, routed through the composition root. A page request cannot dispatch arbitrary gameplay or directly write simulation fields. Portable import is an explicit restore request; presentation should clear an old plan and reproject the scene only after validation succeeds. Browser storage persistence, download/file-picker behavior and actual web rendering require their own exercised platform evidence. Passing text-restoration tests does not establish those browser behaviors. See [ADR-016](DECISIONS.md#adr-016-portable-imports-share-the-validated-restore-boundary).
