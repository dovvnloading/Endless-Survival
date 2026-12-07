# Endless Survival — Decision Log

**Updated:** 2026-12-07. Entries separate an accepted architectural direction from a feature being fully implemented or visually approved. Supersede entries with a new record; preserve the reason for the earlier choice.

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

**Date:** 2026-12-07 · **Status:** implemented and behaviorally tested.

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

## ADR-009: Measured milestones before more systems

**Date:** 2026-12-07 · **Status:** accepted production policy.

**Decision:** Complete and critique Witness Nine before adding biomes, a large recipe catalogue or a generated open world. Keep implemented features, measured acceptance and planned directions distinct. Track technical debt with a triggering need and an acceptance condition.

**Consequences:** The first finite-resource scene establishes rules and tooling, not a balanced indefinite-survival loop. Character anatomy, target-hardware lighting, regional persistence and sustainable provisioning remain milestone work. A failed visual gate demands improvement or explicit provisional status, not an appeal to the word “prototype.”
