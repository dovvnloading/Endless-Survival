# Endless Survival — Open-world production plan

**Direction approved by the owner:** 2026-12-08. **Current scope:** the [Basin Circuit expansion](BASIN_EXPANSION.md) supersedes this document's initial 512 m geography and schema-3 plan after the owner's explicit request to expand exploration substantially. The active world is now 1,536 × 1,536 m, with five districts, 20 sites, 24 routes, persistent fieldwork and schema-4 saves with tested schema-3 migration. Its [spatial plot](media/expanded-basin-plan.svg) and [validation record](BASIN_EXPANSION_VALIDATION.md) are the current expansion authority.

**Initial expedition design and evidence below:** Sections 1–9 retain the first real-time increment's design, dependencies and inspected results. Their original eight-site coordinates, four-route lengths and 512 m scope describe PR #1, now merged. Shared clock, consequence, craft, platform and evidence principles continue to apply. Historical screenshots and counts are not silently promoted to acceptance of the expanded content.

The new product direction is **continuous, directly controlled open-world exploration**. The earlier long-turn interaction model is superseded. The original setting, consequential survival, independent world evolution, finite resources and physically credible craft remain useful foundations. Historical bibles and validation reports describe their own revisions and must not be mistaken for current play instructions.

## Current interaction and delivery increment

The current basin remains 1,536 × 1,536 m with unchanged schema-4 geography and save identity. The latest increment improves how that country is played and delivered:

- **Continuous use:** drinking and eating progress while walking; sprint is limited to walking speed until completion. Physical work and treatment still cancel on movement. Exact durations, start costs, hazards and saved unfinished progress remain authoritative.
- **Exploration framing:** a camera with a 72° field of view, 7 m default boom and 1,400 m far plane shows the landscape beyond the local detail window. A fixed 10,368-triangle mesh samples the same geography behind the existing horizon, with bounded joined edges and no extra shadow pass. Four outer survey structures remain visible to 1,250 m.
- **Interface:** compact edge information, contextual task feedback, clickable quick-use supplies, a live work sidebar and fitted reading/pause panels give the world more screen area. The atlas shows player heading and a progress legend.
- **Software fallback:** public Minimum explicitly disables sun shadows while retaining the same world and full-resolution interface. Quality, Balanced and Performance restore them. The final browser gate passed 55 checks; the 500 ms stall pause and all focus, movement and persistence checks remain in force. [ADR-028](DECISIONS.md#adr-028-make-minimum-sun-shadows-an-explicit-public-tradeoff) records the measured reason and visual compromise.
- **Delivery:** after the public Pages shell was found serving the historical command flow, accepted real-time revision `4b8818037d8fcfd162b024a3c68a06eb96215ff4` was explicitly published by [run 48222609816](https://github.com/dovvnloading/Endless-Survival/actions/runs/48222609816). The public HTTP manifest and pack were checked against that revision; [live-site evidence](REALTIME_RELEASE_VALIDATION.md#live-public-verification) separates public-URL CI interaction from the blocked local/cloud attempts. Revision-stamped exports and content-addressed packs retain the exact payload identity.

The [current release validation](REALTIME_RELEASE_VALIDATION.md) records this increment's checks, images and publication result. Wider visibility and headless tests do not certify smooth device performance, denser ecology or production art. Sections 1–9 below retain the initial PR #1 design; the current contracts above and in the bibles take precedence where interaction or presentation has changed.

## 1. What changes, and why

The starting M1 baseline provided a small working survival economy inside an approximately 64 × 56 m logical domain. Its authoritative command resolved every elapsed minute synchronously, then presentation animated the result. Its rain followed two repeating daily windows; saved time already changed the lighting. Those systems did not provide continuous exploration, regional weather, enterable interiors or production character motion. The current [architecture](ARCHITECTURE.md), [game bible](GAME_BIBLE.md) and [art bible](ART_BIBLE.md) describe the expedition contract; [historical M1 validation](VALIDATION.md) preserves the starting evidence.

This increment changes the unit of play. The player walks, looks, observes a changing sky, approaches a physical worksite and starts a task that proceeds while the world continues. Movement or cancellation can interrupt work. The visible character, survival consequences and stored position describe the same journey. There is no turn-ending button in the expedition flow.

The executable scope is one **512 × 512 m bounded region**, or 0.262144 km², containing the original station and four outward destinations. This size is a deliberate first regional acceptance target. It creates room for routes, landmarks and return journeys while keeping terrain, collision, persistence and performance inspectable. It is not an infinite world or a claim that production content already fills every hectare.

### The experience loop

1. **Read the place.** Look at daylight, cloud cover, wind, water and the nearby sounding station. The HUD gives immediate condition and work feedback without covering the view with a planning dashboard.
2. **Choose a destination and route.** Head for a ridge, relay, marsh or quarry. A sheltered route, a direct low crossing and an exposed overlook should present different costs.
3. **Move continuously.** Walk or sprint with direct control; camera movement is independent of simulation authority. Ground height, solid footprints and water depth constrain movement.
4. **Investigate and work.** Approach a site, inspect a clear action and start it. Progress remains visible. Cancellation preserves time and consumed items; it does not grant unfinished rewards.
5. **Adapt to change.** Sunset, a wet front, rising brine, fatigue and wet clothing can change the return decision. Sheltering should make an observable difference.
6. **Return with history.** The station, collected supplies, discovered sites, body state and work consequences survive save/load. Later production work will give other inhabitants their own persistent history.

The first-session design question becomes: **How far can I range, what can I learn or secure there, and which way should I return as conditions change?** Early playtests must show that this creates decisions beyond repeatedly servicing condition bars.

## 2. Plot the region before populating it

![Coordinate-accurate Rill Basin expedition schematic](media/rill-basin-expedition-plan.svg)

The [standalone spatial plot](media/rill-basin-expedition-plan.svg) is a design diagram. Site positions, region limits, scale and 64 m grid are exact. Terrain zones and channel width are schematic. Four solid route polylines match the authored `expedition_world.gd` corridors. The dashed ridge-to-quarry extension is a future connection hypothesis. Neither the plot nor a route line promises that adjacent ground is safe at every pressure state.

### Coordinate contract

- One world unit is one metre. Y is up; **north is −Z**; east is +X.
- The region covers X and Z from −256 m to +256 m. The opening position is X = −4 m, Z = +6 m; authored corridor lengths are measured from that opening, not from the shelter.
- The original station terrain is retained inside approximately 32 m of the origin and blended into regional terrain by approximately 70 m. This is a continuity constraint, not a historical-save compatibility promise.
- The winding channel runs broadly north–south around the eastern side of Witness Nine. Raised crossing shelves are authored near Z = −54 m and Z = +62 m.
- Geography owns height, traversability, solid footprints and work anchors. Presentation samples that definition. Decorative forms cannot silently become a second collision surface.

| Site | World X / Z in metres | Intended function in this slice | Production development after acceptance |
| --- | --- | --- | --- |
| Gauge-house approach | −8 / −2 | Shelter work, provisions, repair and return anchor | Enterable refuge, usable door, believable interior acoustics and work stations |
| Gauge-house model origin | −8 / −6 | Existing original building and catchment | Structure, interior/exterior continuity, climb/contact review |
| Sounding mast | 2 / −2 | Familiar observation and survey point | Readable instruments, tactile work and imperfect regional forecast |
| Stranded cargo | 8 / 8 | Finite recovery opportunity near the water | Recovery animation, object handling and evidence of prior passage |
| Salt reeds | 4 / 12 | Existing finite forage and root loop | Habitat variation, depletion silhouettes and harvesting contact |
| Cairn Ridge | −98 / −84 | Northwest destination and elevated orientation point | Distinct geological formation, wind exposure and long-view composition |
| Relay | 88 / −110 | Northeast destination reached across the northern shelf | A credible station whose construction and signal function are authored together |
| Saltmarsh | 88 / 116 | Southeast wetland destination and southern crossing incentive | Distinct wetland ecology, readable safe margins and connected water behavior |
| Old Quarry | −142 / 96 | Southwest destination and western circuit anchor | Worked strata, extraction history, supported structures and differentiated material salvage |

### Route hypotheses and exposure tradeoffs

The lengths below are two-dimensional sums along the plotted polylines, rounded to the nearest metre. The first four match the implementation corridors after traversal review corrected earlier direct sketches that crossed the house, steep terrain and rocks. Ground-following travel will be longer; final walkability and actual travel time require traversal tests. They are useful for comparing the scale of alternatives, not for presenting a perfect forecast to the player.

| Route | Plotted anchors | Plan length | Decision to establish |
| --- | --- | ---: | --- |
| Northern shelf to relay | Opening → (−12, 3) → (−13, −10) → (−2, −18) → (0, −54) → (38, −54) → relay | 184 m one way | Authored corridor around the station's solid footprint and over the northern raised shelf. Review slope and shoreline at multiple tide levels. |
| Western ascent to ridge | Opening → (−12, 20) → (−35, 26) → (−60, −28) → (−101, −78) → ridge | 171 m one way | Authored approach avoids the central scarp and cairn rocks. Ascent buys orientation and a discovery; height alone is not shelter from wind. |
| Southern shelf to marsh | Opening → (−10, 10) → (−10, 40) → (0, 62) → (48, 62) → marsh | 177 m one way | Authored southern crossing with wet margins. Keep the safe shelf readable while adjacent low ground changes. |
| Western approach to quarry | Opening → (−68, 52) → (−126, 82) → (−142, 88) → quarry | 169 m one way | Authored quarry approach deliberately skirts solid rock clusters instead of passing through a landmark mesh. |
| Proposed western circuit | Ridge approach above → (−138, −24) → (−156, 36) → quarry → reverse quarry approach | 536 m loop | Future ridge-to-quarry connection would offer a distinct return journey. That connecting leg is not currently an accepted navigation corridor; validate or revise it before exposing it as a recommended route. |

### Geography acceptance before more landmarks

Walk every proposed connection in both directions at low, intermediate and high brine, then repeat the representative route in rain and darkness. Record impassable segments, foot contact, sightlines, steep shortcuts, places where scenery contradicts collision and the first point at which a danger becomes readable. Revise routes or terrain from those observations. More destination icons do not compensate for a broken crossing.

The region boundary must be understandable in the actual view. A field map may show the extent, but an invisible wall across apparently endless traversable ground remains a defect. Production approaches include readable topography and context-specific boundary feedback; they do not require an infinite generator.

## 3. Architecture and implementation ownership

The new runtime keeps the existing pure simulation and original assets. It introduces a real-time expedition layer rather than distributing authoritative state across render nodes.

```mermaid
flowchart TD
    Input["Direct input and pause lifecycle"] --> Clock["Fixed-step application clock"]
    Clock --> Core["Expedition state and jobs"]
    Geography["Shared region geography"] --> Core
    Weather["Deterministic weather fronts"] --> Core
    Legacy["Survival and provisioning rules"] --> Core
    Core --> Store["Validated schema 3 snapshots"]
    Core --> View["World, camera, HUD and sound"]
    Geography --> View
    Weather --> View
    Core --> Tests["Replay, traversal and conservation tests"]
    Store --> Tests
```

### Clock and authority contract

The application delivers **20 fixed ticks per second**, each representing 50 ms of active play. The expedition uses **40 ticks per world minute**, so one game minute takes two active real seconds and a complete day takes **48 active real minutes**. The existing 240-world-minute pressure cycle therefore takes **eight active real minutes**. This is accelerated game time, not a physical claim about regional geology.

Integer millimetres hold authoritative X/Z position. Persist the fixed-tick remainder, relevant exposure accumulators, body wetness, stamina and active-job progress. A cell used by legacy rules is a projection of continuous position; it cannot independently teleport the player. Height and collision decisions use the shared geography, with the same one-metre triangulation used by near terrain. Rendering can interpolate between accepted states but cannot invent a movement outcome.

The fixed-step driver caps frame catch-up at 0.5 seconds and pauses explicitly after a longer stall. Manual pause, focus loss and relevant modal UI stop the game clock and clear held movement. Resume begins without accumulating unattended time. That policy must also be exercised in the browser; native focus tests do not establish browser visibility behavior.

Survival needs and recovery remain coarse completed-minute rules in this increment. Any movement in an interval charges its movement physiology; shelter/rest recovery requires a complete protected interval. A 30-minute rest started midminute therefore earns 29 full recovery-minute updates while still taking exactly 30 world minutes. Pending activity/exposure is saved, so loading cannot erase that cost. Fractional physiology is later tuning work, not a claim of this slice.

Godot distinguishes fixed physics/game ticks from rendered frames and documents interpolation between accepted states to smooth their different rates. This supports the chosen boundary, but the project must still test its own driver and input behavior. See the official [fixed-timestep introduction](https://docs.godotengine.org/en/4.5/tutorials/physics/interpolation/physics_interpolation_introduction.html).

### Work and interruption contract

`Expedition` exposes `new_game`, `snapshot`, `step(direction, sprint)`, `position_m`, `clock_minutes`, `weather`, `preview_action`, `start_action`, `cancel_action`, `job_progress` and `nearest_site`. Public action input is validated before mutation. The active job proceeds through the same authoritative ticks as movement and environment updates.

At the selected time scale, existing primitive durations imply a 20-second survey, 40-second cargo recovery, 30-second reed gathering, 90-second roof repair, 10-second water draw, 40-second root harvest, 30-second cook, eight-second meal, four-second drink and ten-second dressing. These are current rule consequences to inspect during playtesting. Long shelter rests remain consequential elapsed work; automatic survival routines and the old `prepare_watch` batch are outside this real-time increment.

Spent-at-start consumables remain spent after cancellation. Completion resources are granted once, only after a complete task. Movement cancels work before traversal proceeds. Flooding, inability to continue and death stop supported work at the authoritative boundary. Rest recovery cannot cancel the world’s needs or weather. Job saves must be validated against known action kinds, total/progress ranges, quoted transfers and remaining completion obligations; restoring cannot spend starting supplies a second time.

### File-by-file implementation matrix

| File | Responsibility | Required review |
| --- | --- | --- |
| `src/expedition_main.gd` | Compose expedition, view, camera, HUD, persistence and browser bridge; translate input and lifecycle events | No duplicate survival rules; correct focus/pause/resume; no raw state edits |
| `src/application/fixed_step_clock.gd` | Deliver fixed ticks, cap catch-up and enforce long-stall policy | Frame partition invariance, bounded work, no resume debt |
| `src/simulation/expedition.gd` | Continuous authoritative traversal, stamina/wetness, cancellable jobs, discovery and elapsed time | Collision, invalid inputs, conserved resources, deterministic continuation |
| `src/simulation/weather.gd` | Pure seeded weather fronts and smooth condition sampling | Reproducible continuity, bounded values, complete seed/time dependence |
| `src/simulation/simulation.gd` and `provisioning.gd` | Retain shared survival/economy behavior through narrow extension hooks | Historical command-policy regressions remain valid; no accidental double minute update |
| `src/content/expedition_world.gd` | Region limits, terrain, one-metre triangle samples, solid geometry, sites and crossing shelves | Visible ground/collision agreement and reachable authored anchors |
| `src/persistence/expedition_store.gd` | Schema 3, full validation and safe save replacement | Rejected imports preserve live state; mid-job/tick restore is exact |
| `src/presentation/expedition_terrain.gd` | 64 m terrain chunks, near/far mesh resolution and water projection | Seams, chunk residency bound, border transitions and startup cost |
| `src/presentation/expedition_view.gd` | Regional assets, actor projection, weather, lighting and visible infrastructure | No authoritative mutation; repeated scene updates cannot restart motion incorrectly |
| `src/presentation/expedition_camera.gd` | Exploration camera, follow/orbit and smooth framing | No camera-induced time changes; safe behavior near slopes and boundaries |
| `src/presentation/expedition_hud.gd` and `field_map.gd` | Immediate feedback, nearby work, journal/map, controls and pause | Legibility, keyboard focus, compact layout and map/world coordinate agreement |
| `src/presentation/shaders/expedition_ground.gdshader`, `expedition_brine.gdshader`, `expedition_grass.gdshader`, `expedition_rain.gdshader`, `expedition_sky.gdshader` | Coherent ground/water response, foliage, rain and sky | Both renderer tiers, no discontinuous weather switch, no shader authority over gameplay |
| `scenes/main.tscn` | Default expedition entry point | Fresh start, saved resume and exported-pack startup |
| `tests/expedition_tests.gd` | New core behavioral regression suite | Real-time-specific replay, cancellation, persistence, weather and movement invariants |
| `tests/expedition_clock_tests.gd`, `expedition_integration.gd`, `expedition_environment_tests.gd` | Actual driver, input composition, authored traversal and render-residency structure | Clock partition/stall tests; injected input; public-step journeys; continuous visible coverage and restore projection |
| `tools/validate.py`, rendered-smoke tooling and web exporter | Integrate new suite with retained regression/build gates | A passing historical suite cannot substitute for actual expedition play |

The old composition root and any explicit legacy benchmark scene are historical validation tools. They must not remain the default player flow or quietly drive the new rendering tests.

### Persistence policy

The expedition writes schema **3**, content identity **`rill-basin-expedition-v1`**, to a separate `user://rill-expedition.json` slot. Old schema-1/2 turn-based watches deliberately reject in this format because they do not define the new geography, fine position, tick phase or work semantics. Preserve their files; explain incompatibility clearly. Do not disguise missing current fields as a migration.

Validate the entire candidate and its integrity before one live-state replacement. Check finite/integer ranges, exact known fields, valid life state, position/cell agreement, region bounds, solid exclusions, bounded logs, weather/body quantities and task consistency. Loading a valid save must reset only transient presentation/held-input state, not simulation history. Corrupt or incompatible input preserves the running expedition.

### Terrain residency

Use 64 m chunks and a bounded **5 × 5 ring** around the player. The inner **3 × 3** uses one-metre spacing; the outer ring uses four-metre spacing. The region has 8 × 8 playable 64 m chunk coordinates. The 25-chunk rendering ring may extend beyond that gameplay extent to provide decorative terrain; it does not enlarge the traversable boundary. Coarse horizon geometry remains cosmetic and must not float above or occlude the traversable surface at a transition. Newly exposed or restored surroundings must retain coarse coverage until their queued meshes are ready.

At full residency, regular terrain alone implies approximately 81,920 triangles before skirts, water and horizon geometry: `9 × 64 × 64 × 2 + 16 × 16 × 16 × 2`. This is a structural estimate, not a measured scene total or performance result. Asset meshes, materials, shadows, overdraw and main-thread generation can dominate regardless of that count.

Godot’s [3D performance guidance](https://docs.godotengine.org/en/4.5/tutorials/performance/optimizing_3d_performance.html) discusses LOD, instancing, culling and loading large terrain in tiles. Apply those techniques where a measured problem exists. A bounded chunk cache is necessary here; it does not establish production streaming, asynchronous asset I/O or off-region simulation.

## 4. Weather and world realism: scope of this pass

The weather model is deterministic regional fronts with smooth blends, rather than a climate solver. Cloud, precipitation, wind, visibility and ambient conditions must be derived from the same seed/time contract. Body wetness is persistent and must distinguish accumulating rain/exposure from subsequent drying. Ground, brine, foliage, rain and sky should respond coherently to conditions; their cosmetic motion can use presentation time without influencing survival.

Saved fractional world time drives daylight, shadow orientation and the night transition. Review dawn, noon, dusk and night. A dark screenshot does not establish a convincing night; navigation, nearby hazards and the refuge should remain readable. Rain must follow the moving player and end at believable ground contact instead of exposing the original scene’s fixed rain rectangle.

**Included in the expedition slice:** continuous direct movement, regional landmarks and discovery, bounded terrain residency, a smooth saved-clock day/night presentation, deterministic weather fronts, wetness/exposure response, existing finite provisioning through cancellable work, a field map, explicit pause and strict expedition saves.

**Still provisional or deferred:** production human anatomy and deformation; foot planting and robust slope locomotion; purpose-made work animation; enterable buildings; connected hydraulics; seasonal climate; wildlife navigation and animation beyond the inherited coarse two-grazer model; human schedules and obligations; final sound recording/mix; terrain destruction; multiple persistent regions; hardware-certified performance; final accessibility and device acceptance.

The [official renderer comparison](https://docs.godotengine.org/en/4.5/tutorials/rendering/renderers.html) distinguishes Compatibility and Forward+ capabilities. The browser uses Compatibility; desktop Forward+ can support richer effects. Inspect both actual outputs. Volumetric fog or a renderer setting cannot compensate for poor geometry, materials, motion or staging.

## 5. Execute in dependent, reviewable increments

| Stage | Concrete work | Exit evidence | Blocks the next stage if… |
| --- | --- | --- | --- |
| A — Establish the contract | Record this map, clock, authority, save incompatibility and new entry-point decision; preserve existing source and evidence | Written plan, coordinate plot, file ownership and test checklist | Time/position ownership is ambiguous |
| B — Build the core | Implement fixed steps, traversal, work lifecycle, weather sampling and schema 3 | Headless deterministic suite, malformed-state tests and retained legacy regressions | Cancelled work rewards, duplicate spending or nonrepeatable continuation remain |
| C — Compose the region | Build shared geography/chunks; add landmark compositions and physical work anchors | Reachability/collision traversal at multiple tide levels; bounded residency | Scenery contradicts movement or a landmark cannot be approached |
| D — Make it playable | Wire input, camera, HUD/map, pause, saves and browser bridge | Real input smoke: walk, sprint, collide, work, cancel, pause, restore | Any default flow still requires a turn commit or loses input/state |
| E — Review the environment | Inspect day/night, dry/wet fronts, material response, water and local shelter | Actual labelled engine captures and motion inspection with tracked defects | Effects conceal unsafe terrain, severe clipping or provisional motion is presented as final |
| F — Package and verify | Full validator, isolated PCK startup, web export, exact-revision CI and browser play when published | Build artifacts, recorded commit and observed test/platform outcomes | A build is labelled playable solely because export succeeded |

Stages B and C can proceed concurrently behind the shared contract. Integration cannot bypass their failure gates. A reviewer who did not write a subsystem should assess it against the listed invariants, then the implementer resolves the findings and the reviewer checks the changed paths.

## 6. Production path toward the AAA quality target

These are acceptance phases, not invented release dates. Estimate staffing and calendar time after measuring asset throughput, reference-hardware cost and external playtest results. The owner’s quality bar is the destination; a single code increment cannot certify every production discipline.

| Phase | Work that changes the experience | Acceptance before expansion |
| --- | --- | --- |
| P1 — Locomotion and physical contact | A reviewed human mesh/rig; locomotion starts/stops/turns; slope-aware feet; work poses; collision shapes aligned to props; camera obstruction handling | Anatomical close review and motion capture; ≤0.10 m ordinary-ground contact error; no conspicuous sliding, wall clipping or repeated foot penetration on the benchmark route |
| P2 — One convincing material/landscape set | Authored geology, layered soil, vegetation habitat, wear, wetness/drying, shoreline detail, deliberate landmark silhouettes, enterable refuge | Each relevant art-bible category reaches at least 3/4 in neutral and gameplay views; retain visible defects and source provenance |
| P3 — Causal local world | Connected water masks and barriers where needed; credible refuge exposure; one scheduled person with a material obligation; a motivated animal with navigation and locomotion; persistent depletion and disturbance | Observed consequences match causes; absent-player evolution and save continuation preserve defined quantities; another person creates an actual decision |
| P4 — Sound, feedback and usability | Location/weather-aware ambience, surface footsteps, work Foley, distance/occlusion, coherent mix; input remapping, sensitivity, text scale, contrast, subtitle/event cues and reduced-motion options | Listening review and sound-independent danger tests; keyboard-only flow; compact/wide window tests; accessibility playtest with recorded findings |
| P5 — Production world delivery | Representative assets with LOD/HLOD, bounded scene/material memory, asynchronous I/O where profiling calls for it, two persistent regions with deliberate catch-up rules | Worst-case traversal stays within adopted budgets; revisiting cannot duplicate supplies/reset damage; local and distant evolution agree on conservation invariants |
| P6 — Release vertical slice | Complete session arcs, settings/save recovery, supported desktop exports, web fallback review, external playtests and regression automation | Repeated observed play sessions; target-GPU captures/timings; supported-platform launch/play/save/restore matrix; production art and audio approval |

Do not advance to a larger map because the present map feels empty. First determine whether it needs better routes, a specific relationship, a distinctive site, stronger motion, or a meaningful reason to leave shelter.

## 7. Verification and review gates

### Authoritative behavior

- Equivalent fixed input histories delivered through 30, 60 and 144 Hz frame partitions reach identical authoritative snapshots. A frame partition test must control input timestamps, not merely hold one key for approximately the same wall time.
- Idle active play advances the clock, environmental conditions, physiology and independent world updates. Pause leaves the complete snapshot unchanged.
- Cardinal and diagonal motion obey the same speed bound. Sprint spending/recovery is bounded; exhaustion cannot create free speed.
- Movement cannot tunnel through expanded solid footprints or leave region bounds. Slope and water checks examine the actual traversed segment, not only its endpoint.
- Invalid inputs and rejected jobs leave the entire snapshot unchanged. Start spending occurs once. Cancellation, flooding and death withhold incomplete rewards.
- Midminute and mid-job save/restore match uninterrupted continuation, including inventory, job quote, RNG, wetness, stamina and journal.
- Corrupt, oversized, missing-field, future-version, wrong-content and inconsistent-position saves reject transactionally.
- Weather values remain within their defined ranges and transition smoothly. Saved seed/time reproduce the same front; rendering does not consume gameplay randomness.

### Integration and presentation

- Exercise actual keyboard and mouse input, including a focused GUI button, modal help, pause/resume, held-key release, focus changes, save/load and restart.
- Render each site and both raised crossings. Verify near/coarse chunk seams, residency bounds, visual ground contact, solid scenery, coastline and map coordinates.
- Capture opening daylight, dusk, night, wet weather, shelter close view and a streamed region edge. Record exact commit, engine, renderer, device, resolution, seed, time and camera.
- Check UI at 1920 × 1080 and 1280 × 800. Primary instructions and failure reasons must fit, remain readable and retain keyboard access.
- Verify native and browser lifecycle separately. Browser hidden-tab throttling, file import/export and save persistence need observed browser evidence.
- Distinguish behavioral success, art acceptance, CPU cost, GPU cost, exported-build startup and published-browser play. None substitutes for another.

### Proposed performance budgets — not measurements

Adopt the hardware tier after a documented run. A useful provisional desktop review configuration is a Ryzen 5 5600-class CPU, RTX 3060-class GPU and 16 GiB RAM at 1920 × 1080, with exact device/driver/settings recorded. This is a proposed reference, not a tested minimum requirement.

| Budget | Provisional target | Measurement method |
| --- | --- | --- |
| Frame delivery | 60 FPS target; p95 ≤16.7 ms; p99 ≤25 ms after warm-up | At least a five-minute repeatable route through chunk changes, weather and all representative sites |
| Authoritative step | p95 <2 ms; p99 <4 ms | Record actual step durations separately from terrain building and rendering |
| Main-thread streaming | ≤2 ms p95 allocation/build work per rendered frame after startup | Profile each chunk boundary; investigate worst spikes rather than average FPS |
| Residency | At most 25 detailed terrain chunks | Automated boundary/corner traversal and repeated return journeys |
| Terrain mesh | Approximately 81,920 regular triangles at full near/far residency, before other geometry | Verify renderer counters and source mesh counts; this is a bounded design estimate |
| Memory | Initial investigation thresholds: 3 GiB total application, 1.5 GiB graphics content | Record peak and retained memory after repeated loops; revise against platform evidence |
| Time stability | Zero authoritative ticks during pause; no unattended resume catch-up | Full snapshot comparison through focus and browser-visibility changes |
| Save behavior | Bounded format and atomic replacement; no partial live restore | Corruption/failure injection plus in-progress task continuation |

Software-rendered timings can reveal regressions but cannot pass the target-GPU budget. A high-quality still frame also cannot pass motion, contact or frame-delivery gates.

## 8. Risk register and decisions that resolve it

| Risk | Evidence to seek | Response / owner |
| --- | --- | --- |
| Continuous motion exposes old cell assumptions | Work through walls; damage on visibly dry ground; position/cell drift | Core + geography: fine-position checks, explicit work anchors, sweep coverage and save consistency |
| Legacy rules and new ticks both advance time | Doubled needs, catchment or ecology at boundaries | Core referee: one minute-update owner, replay and finite-resource accounting |
| Cancellable tasks duplicate rewards or spend twice on restore | Repeated cancel/resume/import sequences | Persistence + core: validate job state, test start/completion exactly once |
| Larger terrain becomes an empty backdrop | Players ignore distant sites or repeat only shelter maintenance | Design review: observe two viable expedition routes and a reason to return differently |
| Chunk generation hitches despite low triangle count | Long spikes during movement, especially web | Rendering: instrument generation/import; stagger or precompute based on measured bottleneck |
| Near/coarse terrain disagrees | Seams, floating horizon, incorrect shore contact | Geography + rendering: identical field, aligned edges, reviewed skirts and corner cases |
| Weather is only visual decoration | Rain leaves body/collection unaffected, or effects disagree | Core + presentation: one weather contract; paired exposure and collection checks |
| Weather obscures all unfinished assets | Attractive distant frame, failed neutral/close review | Art referee: explicit neutral captures and retained provisional classification |
| Existing character fails the closer camera | Sliding, stiff gait, poor anatomy, bad slope contact | Character production: P1 gate before hero-asset approval |
| Focus/menu behavior continues unintended movement | Drift while typing, game time after returning to a hidden tab | Application + browser QA: pause, clear intents and reject resume debt |
| Save rejection appears to delete prior progress | Old slot overwritten or missing explanation | Persistence + UI: separate expedition slot and explicit format-incompatibility message |
| “Passed tests” is mistaken for AAA completion | Broad claim unsupported by screenshots, motion, audio or hardware | Release reviewer: exact evidence matrix and open gates in the delivery report |

## 9. Observed delivery and open acceptance

Runtime source **[`d924b31188e8e61efd60f21edd7ec9b8dde5b5b6`](https://github.com/dovvnloading/Endless-Survival/commit/d924b31188e8e61efd60f21edd7ec9b8dde5b5b6)** implements the real-time regional expedition described above. The [evidence provenance index](../reports/expedition-evidence.json) connects the retained reports and images to their exact revisions, CI runs and artifacts. The [validation record](EXPEDITION_VALIDATION.md) preserves failed earlier visual runs, independent referee findings, the corrective work and the final review scope.

| Delivered work | Observed evidence | Remaining acceptance |
| --- | --- | --- |
| Continuous movement, elapsed world, work and saves | Four expedition suites total **369 checks**, alongside retained rules, original-asset integrity and packed startup in the [full validator](../reports/expedition-validation.json). [Core results](../reports/expedition-tests.json) cover authoritative behavior and continuation. | Actual end-to-end human play and supported-platform input/save sessions. |
| Shared region, paths and bounded projection | [120 environment checks](../reports/expedition-environment.json), including continuous public-step journeys to all four outward sites from low and crest starting fixtures, collision/depth agreement, restore projection and complete bounded residency. | Out/return journeys at intermediate tides and adverse conditions, every site/crossing in motion, boundary readability and dense content review. |
| Corrected atmosphere, ground shadows and exploration composition | [Native run 48112718162, job 147641852742](https://github.com/dovvnloading/Endless-Survival/actions/runs/48112718162/job/147641852742) passed **63 checks, 0 failures** and produced six ordinary views plus two separate diagnostics. The [raw report](../reports/expedition-render.json) records exact state, camera, renderer and images. | Production materials/anatomy/animation, broad camera and weather-motion coverage, Forward+ hardware review and real audio listening. |
| Evidence-led shadow correction | The [eight-case diagnostic](../reports/expedition-shadow-diagnostic.json) isolated terrain self-shadowing. Normal bias 4.0 cleared bands while retaining avatar/house contact; final ordinary opening and ridge views were inspected afterward. | Other sun angles, platforms and target-device rendering remain part of the broader visual gate. |
| Reproducible browser package | The [pinned web export](../reports/expedition-web-build.json) passed structural runtime, relative-asset, PCK and WASM checks. | Actual WebGL movement/work, focus, resize/fullscreen, midtask save/reload and portable import/export; no new deployment or browser-play success is inferred from export. |

The final ordinary gallery is [opening](media/expedition-opening.png), [map](media/expedition-map.png), [dusk](media/expedition-dusk.png), [night](media/expedition-night.png), [rain](media/expedition-rain.png) and [ridge overlook](media/expedition-ridge.png). The [sun-shadow-disabled opening](media/expedition-opening-shadows-disabled-diagnostic.png) is an explicit rendering treatment. The [obstructed ridge arrival](media/expedition-ridge-arrival-obstruction-diagnostic.png) uses normal rendering and is retained before the landscape view. Reaching that overlook required **36 public steps, cumulative 948 → 984**, back toward the existing `(-101, -78)` waypoint; its 16.04° camera elevation and 18 m distance then remained unobstructed.

The reviewed native conditions were **Compatibility, X11, llvmpipe (LLVM 20.1.2, 256 bits), 1600 × 1000, seed 81733**. Regular ground bands are absent in opening and ridge, clear sky/clouds and restrained reeds are visible, and dusk/night/rain retain readable refuge and shoreline contrast. The scenario recorded **179 sampled frames**, **635.985 s** internally (**649.504 s** including launch), with **p50 2,448.884 ms / p95 6,690.578 ms**. Those software-runner observations establish neither a hardware budget nor a frame-rate improvement against differently framed earlier runs.

The delivery establishes a tested regional foundation and the named visual corrections. P1–P6 remain production gates: current models, locomotion, landscape density, water/cloud detail and audio remain provisional; actual browser/exported-desktop play, target-GPU profiling and human expedition balance still need direct evidence. Expansion should follow those measurements and reviews.

### Primary technical references

- Godot 4.5: [Physics ticks, rendered frames and interpolation](https://docs.godotengine.org/en/4.5/tutorials/physics/interpolation/physics_interpolation_introduction.html).
- Godot 4.5: [3D performance, LOD, instancing and tiled worlds](https://docs.godotengine.org/en/4.5/tutorials/performance/optimizing_3d_performance.html).
- Godot 4.5: [Renderer capability comparison](https://docs.godotengine.org/en/4.5/tutorials/rendering/renderers.html).

These references were read on 2026-12-08. They establish engine mechanisms, not evidence that this project has achieved its quality or performance targets.
