# Endless Survival — Decision Log

## ADR-028: Make Minimum sun shadows an explicit public tradeoff

**Date:** 2026-12-08 · **Status:** implemented public fallback; 55-check browser candidate accepted; published revision `4b8818037d8fcfd162b024a3c68a06eb96215ff4` verified by HTTP, with live-interaction results recorded separately.

**Problem and evidence:** The corrected real-time browser candidate passed 47 checks, but two subsequent publication attempts on the same runtime failed when Minimum SwiftShader frame delivery crossed the unchanged 500 ms safeguard. Native headless camera/projection work measured only a few milliseconds, and reducing the shadow atlas from 512 to 256 pixels showed no reliable gain. A matched native **sun shadows on → off → on** diagnostic at 1280 × 800, Minimum scale, constant 512-pixel atlas and full depth precision reduced draw calls **212 → 113 → 212** and rendered primitives **441,051 → 227,539 → 441,051**. Mean awaited-frame times were **115.30 → 76.91 → 96.73 ms** on llvmpipe. Scene, camera, geometry, interface and complete simulation state stayed fixed. The [diagnostic and inspected images](../reports/realtime-shadow-pass-diagnostic/README.md) establish a native rendering-cost reduction, not SwiftShader throughput or smooth-play acceptance. The [release record](REALTIME_RELEASE_VALIDATION.md) retains the actual browser outcomes.

**Decision:** Keep Quality, Balanced and Performance unchanged. Amend only public Minimum to disable the sun's shadow pass, with **“sun shadows off”** in its label and an explicit description of the loss. Retain 25% 3D width/height, no MSAA, the configured 512-pixel atlas and full shadow depth precision. Preserve sunlight, materials, terrain, scenery, collision, sun range/splits/bias, simulation, saves and the 500 ms stall pause. This supersedes only ADR-026's retention of sun shadows in Minimum; its earlier evidence retains its original settings.

**Boundary and restoration:** `Graphics.PRESETS` owns the requested flag; the view applies it when creating the sun and on every ordinary graphics selection. Selecting another preset explicitly restores sun shadows; a fresh session still starts in Quality. Metrics and the browser summary expose the actual `sun.shadow_enabled` property as read-only `sun_shadows_enabled`. There is no new browser command, stored graphics field, private CI mode, automatic preset change or automatic resume.

**Acceptance and limits:** Runtime fingerprint `7cb74f8b3ed95108b539c5390b8bcdf617c108c0988f25fa97cf29dbefae9528` passed the final 55-check exported-browser gate in public Minimum, including actual sun-shadow observations through ordinary G selection and fresh reload. The [current release record](REALTIME_RELEASE_VALIDATION.md) retains the full validator, native Quality/public-Minimum review and browser movement, pause/focus/stall, resize, map and persistence outcomes. [Live-site evidence](REALTIME_RELEASE_VALIDATION.md#live-public-verification) records public HTTP identity, public-URL CI interaction and the blocked local/cloud attempts separately. Minimum's missing cast shadows remain an explicit visual compromise; functional software-renderer acceptance does not certify smooth play, Quality browser performance or target hardware.

## ADR-027: Make the real-time expedition visible, usable and identifiable in delivery

**Date:** 2026-12-08 · **Status:** implemented; corrected browser candidate accepted and published revision `4b8818037d8fcfd162b024a3c68a06eb96215ff4` verified by HTTP; live-interaction results retain their own scope.

**Problem:** The owner again encountered a small command-based game and rejected its interface. Inspection of the public Pages shell found historical “Enter commits” and “Consequential turns” language even though the real-time, expanded-basin source had merged. The current source also retained large persistent HUD panels, a high/narrow camera, short distant visibility and consumption that cancelled on any movement. Source integration alone had not delivered the requested experience to the public page.

**Decision:** Keep the continuous fixed-step expedition and its existing 1,536 m basin. Allow carried drinking/eating to finish while walking, at walking speed when sprint is held. Preserve exact task duration, starting costs, danger checks, cancellation, reward timing and unfinished-job saves; physical work and treatment still cancel on movement. Replace the persistent panel layout with compact edge instruments, contextual quotes/progress, supply buttons, a live work sidebar and window-fitted reading/pause overlays. Keep each control on the existing action and lifecycle boundaries.

Use a 72° field of view, 7 m default camera boom, lower viewing angle and 1,400 m far plane. Add one immutable 10,368-triangle backdrop sampled from the shared geography behind the existing 144-tile moving horizon. Clip away its overlap and join the 16 m / 64 m edges with at most 832 triangles. The background casts no shadows and is not rebuilt while walking. Keep the four outer survey structures visible to 1,250 m. This changes presentation coverage, not playable bounds, collision, resources or save identity.

Stamp exported builds with their full source revision and dirty-worktree flag, preserve payload size/digest in `build-info.json`, and give the game pack a content-addressed filename. Make the browser canvas occupy the play area while retaining accessible session controls. Publish the accepted revision explicitly, then inspect the live revision and actual direct movement. A merged branch, successful export or changed landing text cannot stand in for that observation. Public revision `4b8818037d8fcfd162b024a3c68a06eb96215ff4` was subsequently verified after [deployment run 48222609816](https://github.com/dovvnloading/Endless-Survival/actions/runs/48222609816); [live-site evidence](REALTIME_RELEASE_VALIDATION.md#live-public-verification) and the [current release record](REALTIME_RELEASE_VALIDATION.md) retain verified HTTP identity, public-URL CI interaction and the local/cloud limitations.

**Evidence and consequences:** Moving-consumption checks cover spending, no early reward, walk-speed enforcement, explicit/stationary cancellation, brine interruption and exact midtask restoration. Distant-terrain checks cover canonical vertices, both seam directions, fixed geometry bounds and one-time mesh construction. Independent review found no conservation or coverage blocker; shader derivatives were moved before distant clipping. The current record retains the final 55-check public-Minimum browser pass, reviewed native and resized-browser images, and observed public release as separate evidence. ADR-028 records Minimum's explicit sun-shadow tradeoff; the earlier 42- and 47-check candidates keep their original source, settings and release outcomes. The provisional art and target-hardware performance limits remain open; a wider camera and a corrected release do not complete them.

## ADR-026: Retain the stall safeguard and provide an explicit software fallback

**Date:** 2026-12-08 · **Status:** implemented fallback and bounded rendering-cost reductions; new renderer/browser results are recorded separately.

**Problem:** Performance passed all 30 browser checks on one SwiftShader runner, but the evidence-only follow-up [run 48181110705](https://github.com/dovvnloading/Endless-Survival/actions/runs/48181110705) failed its first resume on the same game source. The clean PR checkout selected Performance through ordinary G input and preserved state, then all 334 frames in the named settled interval exceeded 500 ms: median window-p50 583.2 ms, maximum 616.7 ms. The focused, visible game correctly paused after a long frame. Waiting longer, retrying Escape or changing status publication would conceal the rendering limit. Both the [raw failure](../reports/basin-browser-performance-failure.json) and [exact provenance](../reports/basin-browser-performance-failure-provenance.json) are retained.

**Decision:** Keep Quality, Balanced and Performance at their existing values and add a fourth public **Minimum** preset: 25% 3D width/height, MSAA off and a 512-pixel directional shadow map. It is a visibly coarse fallback for software renderers or very slow devices. Interface resolution, world geometry, simulation, collision, shadow range/cascades/bias/depth, saves and fresh-session Quality remain unchanged. Select it through the ordinary pause menu or G. Software CI explicitly requests `--quality minimum`; its reports identify that tier. There is no private rendering switch, automatic resume, extra simulation delivery or change to the 500 ms safeguard.

**Rendering work:** Skip ground grain noise only when its exact blend weight is zero, and strata noise only when the rock contribution is zero. Keep derivative calculations outside branches and preserve partial blends. For below-horizon sky rays, compute the existing final ground-color result without first calculating clouds, discs and stars that will be overwritten. Reuse the camera's initial clearance endpoint only when the final request has exactly the same angle and length within that call; retain all other sweeps and avoid cross-frame caching. These reductions require actual shader compilation and matched-pose visual review; the current [validation record](BASIN_EXPANSION_VALIDATION.md#current-native-and-minimum-browser-acceptance) records the observed result and its limits.

**Acceptance:** Test all four tiers through public GUI/keyboard controls, including byte-identical unfinished-task state and saves, invalid selections and explicit resume. Run the full validator and new native/browser gates. A Minimum functional pass does not certify Performance on every software runner, Quality browser playability, smooth hardware frame delivery or production art. The prior pass and failure keep their original scope.

## ADR-025: Offer explicit rendering tiers without changing time or geography

**Date:** 2026-12-08 · **Status:** implemented player choice; runtime/browser outcomes remain separately measured.

**Problem:** Actual software-renderer evidence at the reference graphics settings exceeded the 500 ms long-frame guard, including settled native views. Lowering the guard or granting extra simulation steps would compromise the unattended-time policy. Players on slower devices need an explicit way to reduce rendering cost.

**Decision:** Add session-only Quality, Balanced and Performance presets to the pause menu, with ordinary G keyboard selection. Preserve the desktop reference default of 100% 3D scale, 4× MSAA and a 4,096-pixel directional shadow map. Balanced uses 75% scale, 2× MSAA and 2,048 pixels; Performance uses 50% scale, no MSAA and 1,024 pixels. Godot's bilinear 3D scaling leaves the 2D interface at full resolution. Keep 32-bit shadow depth, light range, cascades, bias, geometry and scenery unchanged. Selection remains paused and clears held input; only an explicit resume restarts ordinary delivery. These explicit presets do not claim to preserve the engine's separate mobile defaults; mobile controls and acceptance remain outside this desktop increment.

**Boundary:** Presentation owns this setting. It neither reads nor writes expedition state or saves. The browser receives only an additional read-only summary field; its five-request command allowlist remains unchanged. A fresh application/browser session restores Quality. CI may select Performance through the same ordinary controls, with the chosen tier recorded; no testing-only render switch or mutable gameplay bridge is introduced.

**Evidence and limits:** The pinned engine's viewport and shadow-atlas API/defaults were inspected directly. Regression checks require unchanged complete snapshots, paused input cleanup, invalid-selection rejection, preset restoration and actual GUI/keyboard routing. The earlier slow native report and the failed browser runs remain recorded. A faster lower tier, if observed, does not certify the default tier on software rendering, hardware performance or AAA presentation.

## ADR-024: Preserve schema-3 expeditions through a strict fieldwork migration

**Date:** 2026-12-08 · **Status:** implemented; authentic earlier fixture and continuation regressions are part of the expansion gate.

**Problem:** The expanded region introduces persistent waystations, finite caches and observation/report records. Treating missing fields as ordinary defaults would hide damaged current saves; rejecting every existing expedition would discard compatible positions and already-started work.

**Decision:** Write schema 4 with content `rill-basin-expedition-v2`. Read schema 3 only after exact old-field, old-geography and canonical-digest validation using frozen `expedition_world_v1.gd`. Deep-copy that valid state, add initial fieldwork and explicit job worksite/quote fields, then validate the entire current snapshot before replacing live state. Preserve every previous field, elapsed tick, pending exposure, inventory and already-spent ingredient. No retroactive rain, reward, movement or elapsed time is inferred.

**Evidence contract:** Commit real mid-cook and mid-drink fixtures generated by the unmodified PR #1 merge. Test exact old-field preservation, deterministic continuation, finite cache quotes, partial water collection, cancelled and restored work, malformed nested values and rejection without live mutation. Check a quoted cache item before normalizing it; untrusted nested objects are not numeric defaults.

**Consequences:** The existing expedition slot remains valid. Schema-1/2 turn watches remain incompatible. The frozen old geography exists for validation, not a second active simulation. Earlier interior terrain and obstacle compatibility must be preserved when changing current geometry. Missing schema-4 fields still reject, and the integrity digest remains corruption detection rather than anti-cheat.

## ADR-023: Expand purposeful exploration within one persistent basin

**Date:** 2026-12-08 · **Status:** implemented expansion; measured validation and production acceptance are recorded separately.

**Problem:** The owner requested the next large development increment and much more exploration after PR #1. Scaling the terrain without persistent destinations would lengthen travel without establishing a new reason to make the journey.

**Decision:** Expand the region from ±256 to ±768 m, nine times its former area, with five districts, 20 destinations and 24 authored connections. Four outer districts each contain a restorable public waystation, finite reserve and survey benchmark, with distinct outbound/return circuits and roads between neighboring districts. The Basin Circuit commission requires the four repairs, four outer observations and a return to file the report at Witness Nine. The atlas owns shared coordinates, routes and stocks; timed fieldwork owns consequences.

**Persistence and rendering:** Keep all small fieldwork records active in the authoritative snapshot. One saved-clock weather sample updates distant repaired collectors; no unloaded-region catch-up or inventory reset is introduced. Rendering remains bounded at 25 terrain chunks and nine scenery chunks, with a recentered 144-tile coarse horizon and capped caches. Roofs/beam camera volumes retain their actual vertical extent, so a walk-under refuge does not become a solid ground-to-roof camera column. Original embedded GLB materials are shared by the new procedural construction meshes.

**Alternatives:** Infinite generation, four disconnected scenes, teleport-only destinations, respawning reserve rewards and a new server/backend are unnecessary for this contract. The prior production sequence's scope limit is superseded by the owner's explicit expansion request; its art, hardware and human-play acceptance requirements remain in force.

**Consequences:** This is one larger authored region with persistent local fieldwork, not a multi-region scheduler or finished AAA world. Every connection requires bidirectional low/mid/high tide traversal, shared physical geometry and a complete survival journey from real starting supplies. The [expansion contract](BASIN_EXPANSION.md) and [validation record](BASIN_EXPANSION_VALIDATION.md) identify implemented behavior, fixes, observed evidence and unresolved balance/art/platform work.

## ADR-022: Separate integration from browser publication

**Date:** 2026-12-08 · **Status:** implemented release gate.

**Problem:** PR #1 changes the default runtime and browser lifecycle, while actual WebGL acceptance remains open. Automatically publishing every merge would treat structural export as browser-play acceptance.

**Decision:** Continue validation and browser artifact builds on pull requests and `main` pushes. Publish only through a manual workflow dispatch on `main`, with `publish=true` and the full `accepted_revision` equal to the checked-out commit. Retain browser acceptance as an explicit release obligation, with its environment and exercised paths recorded before dispatch.

**Consequences:** The reviewed regional runtime can integrate without replacing the public build. This gate makes no claim that browser performance, portable-file interaction or hardware acceptance has passed. It supersedes ADR-017's automatic main-branch publication behavior.

**Updated:** 2026-12-08. Entries separate accepted direction, implemented source and observed acceptance. ADR-018–028 establish the current real-time expedition, expanded basin, migration, rendering choices and release boundary. Earlier entries retain their historical rationale and evidence; they do not override the owner’s direction. See the [expanded basin contract](BASIN_EXPANSION.md) and [original production plan](OPEN_WORLD_PRODUCTION_PLAN.md).

## ADR-001: Native Godot foundation

**Date:** 2026-12-07 · **Status:** accepted for the founding desktop milestone.

**Problem:** Establish a repeatable native game workflow that supports 3D scene craft and independent simulation without making the first playable environment an engine-development project.

**Decision:** Use Godot 4.5.1 Standard, typed GDScript and explicit pure-data simulation objects. Pin the version rather than following an unqualified latest release. Retain native-extension options only for demonstrated hot paths.

**Alternatives considered:**

| Alternative | Potential fit | Why it was not selected for this foundation |
| --- | --- | --- |
| Unreal Engine | A serious candidate for a team invested in a high-end content/renderer workflow. | That investment and its project/tooling requirements are not established here. No requirement in the first slice justifies switching before measuring Godot's actual limits. This is not a claim that Godot matches Unreal at every scale. |
| Unity | A credible native C# production option with a different editor/content ecosystem. | No existing Unity project or team workflow supplies a migration advantage. The present Godot toolchain is available, compact and testable for the required scene. No comparative engine benchmark was performed. |
| Browser-first custom stack | Easy distribution and rapid interface iteration. | Desktop editor/content work and native rendering are the product focus. A bespoke web renderer would create additional engine and asset-pipeline responsibilities before the game's rules are proven. A browser companion can be evaluated later for a concrete purpose. |
| Custom native engine | Full control over representation and performance. | Too much infrastructure precedes learning whether the game works. The founding risks are design, craft and integration, not lack of a custom renderer. |

**Consequences:** We own the simulation boundaries and asset standards. We do not assume GDScript performance is sufficient for an unbounded world. Revisit after a representative content scene or region simulation fails a documented budget despite measured optimization.

**Sources:** [Godot 4.5.1 archive](https://godotengine.org/download/archive/4.5.1-stable/), [scene organization](https://docs.godotengine.org/en/4.5/tutorials/best_practices/scene_organization.html), [command-line workflow](https://docs.godotengine.org/en/4.5/tutorials/editor/command_line_tutorial.html). Tool downloads require pinned-version checksum verification; version changes must update that tooling and validation together.

## ADR-002: The Sounding, a functioning country with time-bound land rights

**Date:** 2026-12-07 · **Status:** accepted creative direction; deeper causes remain deliberately unresolved.

**Decision:** Set the game in inhabited basins where cold mineral brine rises and falls through the ground. Working societies measure, lease and contest the safe intervals of low country. Witness stations connect forecasting to cultural responsibility. Witness Nine is a neglected local station, not the last building after a global collapse.

**Rationale:** Pressure, routes, ecology, work, shelter and civic obligations can all interact through one understandable clock. A gauge-house, sounding mast and stranded cargo are useful objects before they are lore decorations. The setting supports local stories and indefinite obligations without requiring a campaign that fixes the world.

**Rejected founding premises:** The Inheritance Forest, The Moving Country and The Calendar War. The [Game Bible](GAME_BIBLE.md#2-premises-considered-and-challenged) preserves their appeal and critical objections. Do not combine their supernatural rules into this setting merely to add novelty.

**Consequences:** The pressure model must remain causally legible. Unsettling mysteries cannot excuse arbitrary deaths or contradictory rules. Originality is a creative hypothesis to test, not a claim that no similar fiction has ever existed. Adult consequences belong in supported systems; gore alone is not a milestone.

## ADR-003: Variable-duration intent with integer minute substeps

**Date:** 2026-12-07 · **Status:** historical command model; superseded for default play by ADR-018/019. Retained for shared-rule regressions.

**Decision:** Actions commit different amounts of world time, processed one minute at a time. Planning and camera controls spend no time. Ecology advances during any accepted action; there is no offline wall-clock punishment.

**Alternatives:** Equal-length global rounds would erase the opportunity cost of long work. Unpausable real time would undermine deliberate planning. Applying an entire action atomically would permit twenty-minute work to ignore a flood halfway through it.

**Consequences:** Costs and risks must be previewed, then revalidated on dispatch. A valid interruption preserves elapsed effects and consumed resources while withholding completion rewards. Movement is quantized and conservatively applies the maximum depth encountered within a minute. This closes a tested dry-to-wet-to-dry traversal exploit, at the cost of coarser exposure accounting than a continuous model.

**Revisit when:** Combat or fine anatomy requires a sub-minute resolution. Introduce a deliberate nested time model instead of quietly mixing frame time into survival rules.

## ADR-004: One authoritative height field, continuous visible terrain

**Date:** 2026-12-07 · **Status:** implemented foundation technique; production terrain quality remains under review.

**Decision:** Use a continuous elevation function with broad terraces, interpolated slopes, irregular separate rock formations and a brine plane. Quantize shared height samples to millimetres for gameplay; keep metre-scale render geometry.

**Alternatives:** Exposed cube stacks would conflict with the visual brief. Full volumetric destruction, cave meshing and fluid dynamics are substantial commitments without a demonstrated need in the founding scene. A separately authored simulation map and render surface would invite invisible walls and false safe ground.

**Consequences:** Overhangs and decorative geology do not create full underground topology. The global level is an approximation that must not be described as connected hydraulic simulation. Floating-point field generation limits replay claims to the pinned engine/content baseline. Production region work may require baked integer navigation data and connected-water masks.

## ADR-005: Isolated state, explicit command boundary and persisted RNG

**Date:** 2026-12-07 · **Status:** implemented and behaviorally tested.

**Decision:** Keep simulation in `RefCounted` modules containing JSON-compatible integer state. Use explicit preload dependencies, stable A* neighbor/tie order, a saved gameplay RNG and a separate cosmetic RNG. Main composes the core and presentation.

**Alternatives:** Authoritative per-actor scene-node scripts would make off-screen evolution, replay and test isolation depend on scene lifetime. A general ECS or event-sourcing framework would add machinery ahead of current needs.

**Consequences:** Presentation is a projection and command requester. Snapshots are deep copies. Tests can exercise the core without loading assets. The dictionary schema still requires explicit validation and disciplined writes; typed GDScript does not make arbitrary dictionary contents type-safe.

## ADR-006: Versioned JSON saves with complete validation and safe replacement

**Date:** 2026-12-07 · **Status:** implemented and behaviorally tested.

**Decision:** Save schema version 1 plus a content revision, canonical-state digest and complete snapshot. Reject malformed, oversized, incompatible or inconsistent data before replacing live state. Write a sibling staging file, validate the written bytes, then rename over the previous save.

**Alternatives:** Serializing scene nodes would tie persistence to render structure. Accepting partially valid state could produce impossible routes, duplicate supplies or broken RNG. Silently trying to load future schemas would hide incompatibilities.

**Consequences:** Current saves deliberately reject unknown versions and content revisions. There is no migration promise, slot UI, anti-cheat guarantee or power-loss durability claim. Future schema changes need an explicit compatibility decision and regression evidence. Failed staging is tested to retain the prior valid file.

## ADR-007: Original procedural source, provisional visual assets

**Date:** 2026-12-07 · **Status:** generator and runtime assets exist; production art approval is open.

**Decision:** Keep editable deterministic Blender source, original texture sources, committed GLBs, import configuration and a manifest with dimensions/counts/digests. Make one cohesive set of station, equipment, geology, vegetation and creature representations.

**Alternatives:** Generic asset packs risk inconsistent scale and an interchangeable identity. Procedural primitive placeholders can help early logic work but cannot be silently promoted to finished characters or environment art. Untraceable external artwork cannot support a sustainable pipeline.

**Observed revision:** An earlier toy-like character representation was rejected and revised with more deliberate anatomical masses, an original armature and idle/walk cycles. Revision is evidence of iteration, not a production approval.

**Consequences:** The generator accelerates iteration, not acceptance. Rigid character skinning, a static grazer, fixed doors and simplified material treatment remain visible limitations. Every promoted asset needs actual engine, close-view and motion evidence against the [Art Bible](ART_BIBLE.md).

## ADR-008: Compatibility reference now, Forward+ art acceptance on hardware

**Date:** 2026-12-07 · **Status:** accepted validation strategy; higher-tier acceptance pending.

**Decision:** Default the founding project to Compatibility so the available software-OpenGL environment can render and expose defects. Keep Forward+ as the intended art tier and conditionally enable its richer effects. Label every capture and timing with the actual backend and hardware.

**Alternatives:** Selecting Forward+ in configuration without rendering it would make an untested feature look complete. Treating a software-rendered image or CPU benchmark as a desktop performance result would be misleading. Dropping the intended art tier solely because the execution environment lacks a GPU would confuse tooling constraints with product direction.

**Consequences:** A fallback screenshot cannot pass the Forward+ hardware gate. The two tiers need direct comparison for materials, exposure, fog, UI legibility and frame distribution. See the [official renderer feature comparison](https://docs.godotengine.org/en/4.5/tutorials/rendering/renderers.html).

**Observed follow-up:** Both Compatibility/OpenGL and Forward+/Vulkan subsequently produced actual native images on software graphics. An excessive Forward+ fog pass was rejected and revised. This closes the question of whether that backend can render the foundation here; it does not close target-hardware performance or production art acceptance.

## ADR-009: Measured milestones before more systems

**Date:** 2026-12-07 · **Status:** evidence/quality principle retained; former map-expansion sequencing superseded by the owner’s regional exploration directive in ADR-018.

**Decision:** Complete and critique Witness Nine before adding biomes, a large recipe catalogue or a generated open world. Keep implemented features, measured acceptance and planned directions distinct. Track technical debt with a triggering need and an acceptance condition.

**Consequences:** The first finite-resource scene establishes rules and tooling, not a balanced indefinite-survival loop. Character anatomy, target-hardware lighting, regional persistence and sustainable provisioning remain milestone work. A failed visual gate demands improvement or explicit provisional status, not an appeal to the word “prototype.”

## ADR-010: Content v2 makes the shared terrain visibly consequential

**Date:** 2026-12-07 · **Status:** implemented; content compatibility deliberately broken.

**Problem:** The first native environment was too flat to establish the promised terrain direction. The shallow-water appearance also lacked a reliable connection to actual ground depth, and the two solid outcrop footprints were incompletely represented in navigation.

**Decision:** Add interpolated northwest shelves to the authoritative height field, complete the outcrop footprints, and derive a render-only height texture from that same field for brine shading. Sample the continuous field during actor presentation. Keep the existing minute-based simulation and logical grid.

**Consequences:** The content identifier changes from `sounding-basin-v1` to `sounding-basin-v2`; save schema version remains 1. V1 content saves are rejected because their traversable terrain no longer describes the current map. No migration is promised for this first founding revision. The water texture is a presentation cache, never a second source of gameplay truth. This is surface terrain with an authored tide, not volumetric terrain or connected fluid simulation.

## ADR-011: Gameplay shortcuts own their input before focused GUI controls

**Date:** 2026-12-07 · **Status:** historical preview/commit controls. Default expedition bindings supersede Enter/Space planning; explicit input ownership remains required.

**Problem:** A focusable HUD button can consume Enter or Space before `_unhandled_input`, either swallowing a selected commitment or activating the wrong control. Tab is also standard keyboard focus navigation, making an unconditional journal shortcut unreliable.

**Decision:** Process Enter commitment and Space wait planning before GUI input, with help-dialog and presentation-busy guards. Fold the journal with J; retain Tab for focus traversal. Keep mouse buttons and on-screen controls available. Native smoke checks deliberately assign button focus before exercising the shortcuts.

**Consequences:** A shortcut has one documented meaning regardless of which ordinary HUD button holds focus. Planning a wait never spends time by itself. Do not fix future input conflicts merely by removing keyboard accessibility from every control.

## ADR-012: A measured provisioning loop before broader crafting

**Date:** 2026-12-07 · **Status:** implemented; first-week policy evidence exists, balance and human-playtest acceptance remain open.

**Problem:** The founding scene contained finite clean water and no implemented food consumption. Surviving longer could not test sustained decisions, and the shelter was primarily a condition-recovery location.

**Decision:** Make the existing station productive through one physical repair: three recovered fittings and two reed bundles restore its catchment. An authored daily rain schedule supplies finite cistern storage. Roots are harvested from accessible patches and cooked with reeds at shelter. Meals, water transfer and 30/120/360-minute rests use the same preview, integer-minute and interruption contracts. Extract these rules into a focused pure provisioning module instead of introducing a general recipe framework.

**Alternatives:** An unrestricted crafting catalogue would expand content ahead of a demonstrated loop. Instant daily inventory grants would hide the infrastructure and time decisions. Random weather would obscure the first economy measurement. Literal overnight root growth would undermine the setting; the stock explicitly represents patches becoming accessible across the basin cycle.

**Evidence:** Two public-command policies survive beyond seven elapsed days with full-state/RNG agreement after a day-three disk reload. A repair-neglect policy exhausts its available clean water at minute 2,187 while still alive. The successful policies perform 67 maintenance intents each, about nine per day. Full traces and the budget are recorded in [M1_ECONOMY](M1_ECONOMY.md).

**Consequences:** This is renewable provisioning with finite stores, not evidence of a balanced endless economy. The safe refuge dominates both successful policies; health remains full. M1 cannot close on these scripts alone. It needs human playtesting and pressures that create distinct viable routines without multiplying repetitive needs. Preserve the measured baseline when changing rates or adding those pressures.

**Recovery correction:** Final review found that the inherited below-150-health interruption stopped even stable sheltered rest after one minute, turning slow healing into hundreds of repeated commands. Rest now continues if dry, sheltered, not bleeding and not losing health in that tick. Critical ongoing damage and dangerous work retain interruption. Four focused regressions protect stable recovery, bleeding, worsening critical thirst and the existing noncritical low-needs behavior; week-policy outcomes are unchanged.

## ADR-013: Preserve valid historical watches with one explicit migration

**Date:** 2026-12-07 · **Status:** retained within the historical schema-1/2 store only. Expedition schema 3 follows ADR-020.

**Decision:** Write schema 2 and read schema 1 only for the unchanged `sounding-basin-v2` content. Validate the old exact schema and its original canonical digest before adding provisioning defaults; then validate the new whole state. Preserve every existing field, including elapsed time, inventory, journal and RNG. Initialize nutrition 800, raw roots zero, broken catchment, two cistern water, zero collection progress and one accessible root patch. Never infer past rain yields.

**Alternatives:** Rejecting every founding save would discard a compatible terrain and valid watch unnecessarily. Treating missing keys as defaults in the ordinary decoder would allow damaged schema-2 saves to masquerade as migrations. A general multi-version migration framework would be premature with one actual historical format.

**Consequences:** The first `sounding-basin-v1` terrain remains incompatible. Unknown/future versions still reject. Successful loading returns whether a migration occurred; subsequent saving writes schema 2. Historical fixture provenance and old-field preservation are regression contracts. ADR-006's original schema-1 decision is superseded by this narrow compatibility policy; its integrity and atomic replacement rules remain in force.

## ADR-014: Infrastructure state must be legible in the actual environment

**Date:** 2026-12-07 · **Status:** implemented presentation increment; individual assets remain provisional.

**Decision:** Model physically connected broken/repaired gutter assemblies, a protected cistern with a moving level pointer, supported construction and a mounted watch lantern. Project repair and water quantity directly from simulation state. Derive rain, wet-ground response and day/night lighting from saved time; keep frame-time rain motion cosmetic. Provide an explicitly neutral lighting mode for close asset inspection alongside normal gameplay captures.

**Rejected revisions:** Unclosed gables, undirected board grain, continuous rust striping and stone textures reading as marble were revised during the shelter pass. An unexplained warm point light prompted the physical lantern fixture. Passing asset hashes or attractive distant silhouettes cannot excuse these close-view defects.

**Consequences:** Terrain, navigation and interaction footprints remain unchanged, so content v2 remains valid. The tank pointer and connector visibility must restore correctly on load. Neutral inspection captures must be labeled; they cannot be presented as ordinary night lighting. Rain wetness is immediate and visual, without persistent drying or wet-clothing state. Work animation, enterable shelter space, character deformation and target-hardware art/performance gates remain open.

## ADR-015: Bounded preparation reuses the existing minute contract

**Date:** 2026-12-07 · **Status:** retained for historical command-policy tests; the default expedition exposes primitive real-time work rather than `prepare_watch`.

**Problem:** Each original successful week policy spent 67 intents on provisions/treatment, including 33 separate drinks. Repeating routine consumption before a known sheltered rest demanded decisions without changing the underlying work.

**Decision:** Add `prepare_watch` at shelter for one requested 30/120/360-minute rest. Quote the minimum zero to two carried water and zero or one ration needed to finish with at least 180 hydration and nutrition, including preparation time. Execute the quoted drinks, meal and rest through their existing primitive commands. Spend each item only when its step begins, preserve completed effects, and stop immediately on interruption or death. Count the whole sequence as one accepted intent. Ordinary rest remains available; there is no implicit drawing, cooking, treatment or repeated autonomous routine.

**Alternatives:** Free instant consumption would change survival costs. Full-reserve topping-up would waste supplies the selected watch does not need. An unbounded automatic-survival mode would conceal decisions and require a new scheduler. Adding a general workflow framework or persisted multi-stage job state is unnecessary for this fixed four-step maximum.

**Evidence:** The controlled pair reaches minute 10,178 with identical physical state, journal, RNG and resource accounting. Manual commitment requires 105 intents; batching requires 73, a reduction of 32 or 30.5%. Both perform the same 63 primitive maintenance actions, including 32 drinks and eight meals, plus 27 rests. The three earlier policies retain their original results. [The retained report](../reports/m1-routine-week.json) contains 10,497 repeated invariant observations across all five runs and normal disk-save continuation. [The earlier M1 report](../reports/m1-first-week.json) remains historical evidence. These counts are automated policy observations, not human playtests or distinct test cases.

**Consequences:** Preview exposes the fixed ordered steps, total duration, item costs and conditional ending reserves. An accepted interrupted routine reports actual begun/completed steps. The 180-unit reserve floor does not guarantee healing or make a hazardous rest safe. The synchronous routine introduces no persistent fields, new save schema or content revision. Safe-refuge dominance remains a design concern despite the lower command burden; the paired evidence isolates grouping and must not be used to attribute every difference from the older policies to batching.

## ADR-016: Portable imports share the validated restore boundary

**Date:** 2026-12-07 · **Status:** core helper and restoration regressions implemented; browser delivery requires separate platform validation.

**Decision:** Expose `SaveStore.restore_text(simulation, text)` as the shared entry point for a native file's contents and a user-selected portable watch. Decode the complete size-limited envelope, validate schema/content/integrity, perform only the existing permitted migration, and replace live state once after success. Failed imports preserve the current watch. Native `load_into` delegates after its capped read; portable export uses `encode(snapshot())`. Save schema 2 and `sounding-basin-v2` remain unchanged.

**Boundary:** The browser adapter publishes a read-only summary and accepts only save/load/export/import/help requests. The composition root routes those requests through existing game services. The page cannot request arbitrary simulation commands, grant inventory or mutate authoritative fields. An import is an explicit watch restore, not a second state-editing API. Presentation invalidates an old plan only after a successful restore.

**Alternatives:** Duplicating save parsing in JavaScript would create conflicting acceptance rules. Defaulting missing current-schema fields would hide damaged saves. Exposing raw simulation mutation for browser testing would undermine the same command boundary the native build establishes.

**Evidence and limits:** Focused tests cover valid current and historical text restoration, deterministic continuation, and unchanged live state after malformed, oversized, corrupt, wrong-content, future-version or incomplete-current-schema input. These tests certify the core restoration boundary. Browser storage durability, file dialogs, downloads, web rendering and published-site behavior need actual browser evidence; native filesystem rename guarantees do not imply browser power-loss durability.

## ADR-017: Static browser distribution preserves the native game

**Date:** 2026-12-07. **Status:** accepted implementation; live deployment and browser acceptance are recorded separately.

**Context:** The owner requested a playable GitHub Pages edition and another development pass. The native project already owns the scene, authoritative long-turn simulation, original assets and validated saves. Reimplementing a browser imitation would split that authority and slow iteration.

**Decision:** Export the exact pinned Godot 4.5.1 Standard project using its official single-threaded Web Compatibility template. Verify the official archive and extracted template hashes. Keep the browser shell outside the PCK, use relative runtime URLs beneath the repository path, and deploy only a fully validated artifact from main through the official pinned Pages actions. Pull requests build without deployment. Keep Web threads, extensions and service workers disabled; the static site requires no cross-origin-isolation workaround or backend.

The shell owns launch/loading/error UI and browser file interactions. A narrow Web-only bridge permits save, load, export, import and help, with a read-only visible-state summary. The shared persistence decoder is the authority for portable imports. Native source remains the same; browser-specific shortcuts preserve browser reload behavior. Canvas policy 0 reserves space for the outer toolbar, and backing device pixel ratio is capped at 1.5. The actual launch capture is identified as a native neutral inspection image.

**Rejected alternatives:** A separate JavaScript game, generated-video mockup, remote streaming server, account-backed saves, threaded export requiring unavailable Pages response headers, or a service worker that complicates deployment freshness without an offline-play requirement.

**Consequences:** The initial payload includes the native scene and WebAssembly engine. Desktop keyboard/mouse remains the interaction target. A passing export or deployment does not prove rendering, saving, gameplay, cross-platform replay or hardware performance. Verify the published site and retain the environment, revision and remaining defects in the validation record. Native executable exports, production art and broader browser/device support remain separate gates. See [Web build](WEB_BUILD.md) for reproducible operations and primary platform references.

## ADR-018: Owner direction changes the game to continuous exploration

**Date:** 2026-12-08 · **Status:** accepted owner direction; implemented default runtime, with art/platform acceptance tracked separately.

**Problem:** The owner explicitly rejected turn-based play and requested open-world exploration, weather, day/night and a thoroughly plotted production path toward high-fidelity realism. The founding contract’s long-turn flow and small scene were therefore no longer the product authority.

**Decision:** Make `scenes/main.tscn` run the real-time `expedition_main.gd` composition. Use direct movement, a perspective camera, nearby interaction, work progressing during world time and explicit pause. Expand Witness Nine into a bounded 512 × 512 m authored region with four outward destinations. Preserve the setting, finite economy, deterministic rules, original assets and validation discipline. Plot coordinates, approaches, scope and dependent gates in `OPEN_WORLD_PRODUCTION_PLAN.md` before further content expansion.

**Supersedes:** ADR-003’s default preview/commit interaction, ADR-009’s former requirement to defer this regional work, and the old Enter/Space controls. Keep `legacy_benchmark.tscn`, the historical command model and its policy tests as clearly labeled regression tools, not the main player flow.

**Consequences:** The region is a substantial exploration foundation, not an infinite world or completed AAA title. Character, work contact, interiors, distinctive regional content, audio and hardware acceptance remain explicit production gates. The new owner direction authorizes this bounded regional increment without weakening evidence or rights requirements.

## ADR-019: Fixed exploration ticks with persisted work and exposure

**Date:** 2026-12-08 · **Status:** implemented; replay, offset-work, cancellation and continuation regressions exercised.

**Decision:** `FixedStepClock` delivers 20 fixed 50 ms steps per active real second; `Expedition.step` owns their gameplay changes. Forty ticks equal one world minute. Store position as integer millimetres and persist tick phase, heading, stamina, wetness, discoveries, active work and partial-minute activity/exposure. Render only accepted state, interpolating position onto the shared terrain surface.

`start_action` revalidates without advancing time, spends starting supplies once and records a known primitive job. Fixed ticks advance it. Movement/cancellation/hazards preserve elapsed effects and withhold completion rewards. Exact segment depth includes endpoints and all relevant triangle-boundary crossings; pending exposure survives save/load. Synchronous `dispatch` rejects in the expedition so legacy execution cannot silently bypass the new clock.

Manual/modal pause, focus loss and a frame gap above 500 ms clear held input and clock remainder. Maximum accepted catch-up is ten steps per frame. The OS clock is used only to detect a stall, never to create survival debt. Resume has no offline catch-up.

**Precision boundary:** Shared physiology remains a conservative whole-minute model. Any movement charges that interval’s exertion; sheltered rest recovery requires a complete resting interval. A 30-minute rest begun between minute boundaries earns 29 whole recovery updates while retaining exactly 1,200 work ticks. The tick-39 start, no-early-completion and midtask-save cases are tested. Fractional body rates remain later tuning work.

**Rejected approach:** Repeatedly dispatching a synchronous wait from a render loop would preserve teleporting turn semantics and make timing authority ambiguous. Distributing authority into character/render nodes would weaken replay and persistence.

## ADR-020: One bounded region and an explicit expedition save format

**Date:** 2026-12-08 · **Status:** implemented; geography, strict decoding and continuation gates exercised.

**Decision:** `expedition_world.gd` owns the ±256 m region, authored route anchors, one-metre piecewise triangle height field, scenery footprints and swept traversal. Terrain presentation uses 64 m chunks with bounded 25-chunk residency and detailed local coverage. Chunk residency controls rendering only; it does not recreate or unload simulation history.

Write schema **3**, content **`rill-basin-expedition-v1`**, to `user://rill-expedition.json`. Validate exact fields, integer ranges, fine-position/cell agreement, solids, tide/time, finite resources, bounded history and active-job consistency before one state replacement. Persist the job’s original transfer quote and already-started progress; loading cannot consume its starting supplies again or erase a wet crossing. Preserve staged writes and validated text import.

Historical schema-1/2 watches deliberately reject in the expedition. Their small geography and synchronous action semantics do not specify fine position, tick phase or in-progress work. Keep their separate old slot and historical reader; do not invent current fields as a silent migration.

**Review correction:** Correctly hashed JSON could bypass the historical blocked-cell checks because parsed numeric arrays contained floats while the exclusion arrays contained integers. Normalize validated coordinate components before solid membership in both the expedition wildlife validator and historical player/wildlife validator. Wire-decoder regressions cover this structural failure independently of the integrity digest.

**Limits:** A render ring is not a persistent multi-region scheduler. The digest detects accidental corruption, not malicious editing. Concurrent writers, backups, power-loss durability and universal historical-save migration remain unclaimed.

## ADR-021: Weather and daylight are shared systems; art approval stays separate

**Date:** 2026-12-08 · **Status:** implemented regional environment; production fidelity and target-hardware acceptance remain separate gates.

**Decision:** Sample seeded 120-world-minute weather fronts from saved time. Blend precipitation, cloud cover, fog, wind and temperature; use the same precipitation for collection/exposure and presentation. Persist clothing and ground dampness so a passing front has consequences. Derive sun/moon/sky/ambient/refuge-light changes from fractional world time, with cosmetic shader motion isolated from gameplay.

The pressure tide remains the founding triangular level approximation. Weather profiles are an authored regional model, not a physical climate. The displayed profile switches at the dominant blend while actual interpolated precipitation stays authoritative. The two grazers retain coarse ecology. Seasons, connected hydraulics, lightning hazards and detailed thermal/material simulation remain future work.

**Quality policy:** Current original assets remain provisional. Perspective motion and close views must expose, not conceal, anatomy, joint, material and contact defects. Current expedition captures require the new scene/harness; historical orthographic captures do not prove new traversal or weather quality. Distinguish native/software rendering, actual WebGL interaction, Forward+ hardware review and headless tests. A shader feature, a passing export or a visually appealing wide frame is not AAA certification.

**Next gate:** Inspect full outward/return journeys through daylight, dusk, night and rain; improve the largest concrete visual/play defect; then measure the named desktop target. The roadmap and production plan define further gates without inventing completed work or release dates.
