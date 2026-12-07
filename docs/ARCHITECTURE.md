# Endless Survival — Architecture

**Updated:** 2026-12-07
**Status:** founding architecture; the local deterministic core and native Compatibility interaction smoke are verified. Production art and target-hardware acceptance remain separate open gates.
**Related authority:** [AGENTS](../AGENTS.md), [Game Bible](GAME_BIBLE.md), [Art Bible](ART_BIBLE.md), [Decisions](DECISIONS.md), [Technical debt](TECHNICAL_DEBT.md).

## 1. Technical position

Endless Survival is a native desktop Godot **4.5.1 Standard** project with typed GDScript. The engine version is pinned in `.godot-version`; it is an intentionally tested baseline, not a claim to be the newest release. The first milestone is one convincing, inspectable environment with deterministic survival decisions. An extensible architecture must make that environment easier to improve before it makes hypothetical future regions possible.

Godot provides an editor, scene/resource workflow, native export path, material system and rendering backends in a compact development environment. Our choice is a fit judgment for this team and founding scope. It is not evidence that Godot, GDScript or the present code will meet an arbitrary open-world entity count or final rendering budget. Engine upgrades require fresh imports, replay tests, save compatibility review and visual comparison; they are not routine silent dependency updates. See [ADR-001](DECISIONS.md#adr-001-native-godot-foundation).

Unreal and Unity remain credible alternatives for different production circumstances. We have not built equivalent scenes in either and make no comparative performance claim. The reason to keep this native foundation is that its current tools support the immediate simulation, asset and editor workflow without building another engine around the prototype. Reconsider it only with a concrete unmet requirement and a measured comparison.

### Renderer tiers

| Tier | Role | Current claim |
| --- | --- | --- |
| Compatibility / OpenGL | Accessible reference backend; the default in `project.godot` during founding validation. | The local validation environment has software OpenGL. Observed captures and timings must identify that software renderer. |
| Forward+ | Intended desktop art tier for evaluating richer lighting, atmosphere and contact. | Conditional effects exist in presentation. Actual hardware visual/performance acceptance remains a gate; the engine having a feature does not prove our scene uses it successfully. |
| Headless | Core tests, imports, validation and export automation. | It proves logic and resource availability, not rendered image quality or GPU frame rate. |

The supported rendering features differ between backends. Keep a useful fallback composition and explicitly review the intended art tier rather than assuming the images match. The official [Godot 4.5 renderer overview](https://docs.godotengine.org/en/4.5/tutorials/rendering/renderers.html) defines that capability boundary.

## 2. Module ownership and dependency direction

| Module | Responsibility | Must not own |
| --- | --- | --- |
| `src/content/world_definition.gd` | World revision, geographic field, grid bounds, solid cells, POIs, tide function and clock formatting. | Live player state, visual scene nodes, frame time. |
| `src/simulation/simulation.gd` | Command validation, intent costs, minute updates, physiology, finite sites, seeded ecology, completion, interruption and journal. | Input, camera, animation, audio, filesystem, scene graph. |
| `src/simulation/pathfinder.gd` | Stable four-neighbor A* over integer cell pairs and current traversability. | Character movement tweens, physics-engine authority, world streaming. |
| `src/persistence/save_store.gd` | Whole-snapshot validation, canonical JSON, integrity digest, staged save replacement and safe loading. | Game rules, UI policy, partial mutation of live state. |
| `src/presentation/terrain_view.gd` | Continuous render mesh, picking surface, brine plane and material parameters derived from content/state. | A competing terrain model or survival calculations. |
| `src/presentation/world_view.gd` | Asset placement, lights, cosmetic scatter, actors, route feedback and read-only state projection. | Authoritative position, random gameplay outcomes, time progression. |
| `src/presentation/orbit_camera.gd` | Orthographic framing, orbit, zoom and pan. | Time or survival state changes. |
| `src/presentation/hud.gd` and `audio_controller.gd` | Action selection, readable previews, journal/status display and audible feedback. | Hidden rule enforcement or gameplay randomness. Automated rendering uses Dummy audio; listening quality remains unverified. |
| `src/main.gd` and `scenes/main.tscn` | Composition root: create the core and views, translate input into commands, coordinate save/load and update presentation. | A second copy of simulation rules. |
| `tools/` and `tests/` | Reproducible generation, validation, deterministic regressions, exports and measured benchmarks. | Runtime dependencies on a developer's machine-specific paths. |

The simulation and pathfinder extend `RefCounted` and use explicit preloads. They can run without a `Node`, autoload, renderer or scene tree. The main scene owns their lifetime. Presentation may read state and request actions; it must not write `sim.state.player`, patch the tide or advance time itself. Tests may construct particular states to isolate a regression, but those fixtures are not runtime shortcuts.

Godot's [scene-organization guidance](https://docs.godotengine.org/en/4.5/tutorials/best_practices/scene_organization.html) supports loose coupling and explicit composition. Our application is deliberately small: no global service locator, ECS framework or dependency-injection framework is needed to maintain these boundaries.

## 3. Authoritative data and units

The simulation state is a JSON-compatible dictionary containing only dictionaries, arrays, strings, booleans and integer authoritative quantities.

| State section | Contents |
| --- | --- |
| Root | Seed, saved RNG state, elapsed minute and accepted-command count. |
| Player | Integer `[x,z]` cell, health, warmth, hydration, fatigue, stress, bleeding, inventory and life state. |
| World | Integer brine level in millimetres, cargo/survey flags, finite reed stock and two identified animals. |
| Journal | At most 32 timestamped entries with bounded text and a known event kind. |

Condition values use **0–1000** internal units. Their display can show percentages without losing integer resolution. Inventory quantities are integer counts. One engine unit is one metre; Y is up; the logical grid uses two-metre cells. The current domain is `x=-16…16`, `z=-14…14`—957 cells, with a center-to-center span of 64 × 56 metres. Visible terrain and background formations can extend outside the playable boundary without implying simulated neighboring regions.

The visible heightfield is continuous. Gameplay samples `height_mm(cell)` from the shared `height_m(x,z)` function and rounds it to millimetres. The field currently uses floating-point sine, exponential and interpolation operations. **This is pinned-engine/content determinism, not a cross-engine or cross-architecture bit-exact terrain specification.** If simulation must be replayed across different math libraries or engine revisions, bake a versioned integer height table or adopt specified fixed-point generation first.

POIs distinguish their render origins from interaction cells. The gauge-house model is centered at world `[-8,-6]`; its interaction cell `[-4,-1]` is at world `[-8,-2]`, outside the closed structure. Solid-cell exclusions represent the building footprint. This foundation does not implement an enterable building or physics-driven character collision.

## 4. Command and time contract

```gdscript
const Simulation = preload("res://src/simulation/simulation.gd")
var simulation = Simulation.new()
simulation.new_game(81733)

var command = {"type": "move", "target": [1, -1]}
var preview = simulation.preview(command)
if preview.ok:
    var result = simulation.dispatch(command)
```

`preview()` is read-only and returns `ok`, `reason`, `duration`, `path`, `risk` and `action_label`. Repeated previews cannot consume RNG, journal entries, inventory or minutes. Invalid dispatches return `elapsed=0` and preserve the complete state. `snapshot()` returns a deep copy.

`dispatch()` returns `ok`, `reason`, `elapsed`, `interrupted` and newly generated `events`. A valid action that is interrupted still has `ok=true`: its intent was accepted and some consequences happened. Presentation must distinguish rejection from partial completion.

The founding action costs are implemented in the core: survey 10 minutes, salvage 20, forage 15, shelter rest 30, bandage 5 and drink 2. Waiting accepts 15, 30 or 60 minutes. Movement costs depend on an A* path, uphill effort and whole-minute rounding, at an approximate baseline of 12 metres per minute. Route planning is the unit of intent; deliberately splitting a journey into many commands introduces rounding costs.

### Minute update order

For each minute of an accepted action:

1. Increment elapsed world time and evaluate the pressure tide.
2. For a movement command, advance adjacent route cells within that minute's effort budget. Recheck each cell against the new brine level before entering it.
3. Apply exposure, hydration, fatigue, stress, injury and life-state consequences.
4. Advance scheduled ecology and pressure-cycle events.
5. Test interruption and death. Stop at that minute if required.

For movement, exposure uses the **maximum brine depth encountered during that minute**, including the starting cell and every traversed cell. This conservative approximation prevents crossing deep water for free merely because a grouped movement finishes on a dry bank. It can charge a full minute of exposure for a shorter wet crossing; finer exposure integration is an explicit future design choice, not an undocumented physics assumption.

Stationary actions interrupt above 0.18 m local brine depth. Abrasive exposure above 0.25 m adds bleeding; depth above 0.42 m blocks ordinary routes and causes severe exposure damage. A newly flooded starting cell may still attempt an escape route if a neighboring safe route exists. Health below the severe-injury threshold interrupts long work; death interrupts at the actual fatal minute.

Consumables are spent when treatment/drinking begins. Completion effects are granted only if the action finishes. Interrupted salvage does not grant cargo; interrupted treatment does not retroactively remove elapsed blood loss; an interrupted drink does not restore hydration. A partial movement keeps the last reached cell. No interrupted command rewinds world time.

## 5. Current independent world evolution

The benchmark starts at local 16:10, elapsed minute zero. Its pressure tide rises linearly from −150 mm to 1350 mm over 120 minutes, then falls over the next 120. This is an authored test waveform, not fluid simulation or a geological model.

Every committed minute affects the player and world. Wildlife updates every 15 minutes, changing reserves and moving toward dry ground or away from a nearby player. Reed stock regenerates by one patch after each 240-minute cycle, capped at four. Cargo stays depleted after recovery. These systems advance during rest and waiting as well as movement. They do not advance while the player studies a menu or closes the game.

Ecological variation uses an explicit persisted Park–Miller generator. The presentation's scatter generator has a separate seed. Rendering a different frame, changing the camera or rebuilding a decorative grass batch cannot consume the simulation random stream.

The current wildlife model is two local actors, not a complete ecosystem. Stress is recorded and can recover, but does not yet change attention or choices. There is no off-region scheduler, settlement economy, combat, NPC social system or weather simulation. Those capabilities require new designs and evidence rather than scaling claims based on this small scene.

## 6. Persistence and compatibility

Save version **1**, current content revision **`sounding-basin-v2`**, consists of an envelope containing `version`, `content_id`, `sha256` and the complete state. The digest is calculated from sorted-key canonical JSON after numeric normalization. It detects accidental corruption; it is not encryption, a signature or an anti-cheat boundary. Revision v2 adds visible northwest terrain shelves and completes both outcrop footprints. It deliberately rejects v1 content saves; the schema itself did not change.

Loading is transactional at the application boundary:

1. Check the on-disk size before reading; reject more than 256 KiB. The string decoder applies the same byte limit before JSON parsing.
2. Validate the complete envelope, exact schema keys, types, integer ranges, cell bounds, structural exclusions, unique wildlife identities and journal ordering.
3. Require valid seed/RNG ranges, actual boolean flags, life state consistent with health, `turn <= minute`, and `brine_mm == water_at(minute)`.
4. Require the known content revision and schema version; normalize JSON numbers to integers and verify the digest.
5. Replace the live state only after all checks pass.

Writing uses a sibling `.tmp` file, flushes and closes it, reads it back through the decoder, then renames it over the destination. Validation or staging-write failure leaves the previous save intact. A failed rename reports an error rather than deleting the destination first. This is a single-process save foundation; durable power-loss guarantees, concurrent writers, slot management, backups and migrations remain separate work.

Unknown/future versions and other content revisions **reject deliberately**. There is no migration system yet. A schema or content change that invalidates saves must either add and test a migration or explicitly declare the break in the decision log and release notes.

## 7. Content and asset pipeline

`tools/generate_assets.py` is the editable source of the founding original meshes, PBR base-color/normal/roughness textures and limited animation. An earlier toy-like character silhouette was rejected; the current surveyor adds deliberate anatomical masses, an armature and idle/walk cycles. That revision remains provisional and still requires character and motion acceptance. Blender 4.3.2 is the generator baseline. The runtime consumes committed `.glb` exports; it does not require Blender. Source texture PNGs remain available for inspection, while GLBs embed their used textures for portable import.

`assets/manifest.json` records source seed, tool version, SHA-256 digests, dimensions, geometry counts, material slots and provisional review status. The asset rights record is `assets/ASSET_LICENSE.md`. Neither a valid manifest nor a successful import approves anatomy, materials, animation or visual craft. The [Art Bible](ART_BIBLE.md) is the acceptance authority.

The terrain uses a continuous sampled mesh with irregular rock meshes and a separate brine surface. Scatter batches may use `MultiMesh`; decorative placements must avoid principal routes and focal interactions. Cosmetic variation and source geometry are reproducible under their recorded tool versions. Changes in Blender's exporter can change binary serialization, so upgrades require a structural and rendered comparison.

## 8. Validation and budgets

| Evidence | Status at founding architecture review | What it proves |
| --- | --- | --- |
| `tests/test_runner.gd` | **126 checks passed locally** on Godot 4.5.1, 2026-12-07. | Behavioral transitions, replay, path rules, interruptions, causal exposure/death, finite rewards and save validation/replacement. |
| `tests/benchmark.gd` | **1,000 accepted commands measured locally**; see the report. | CPU cost of the stated small simulation workload. |
| Rendered interaction smoke | **24 checks passed**, no failures, at 1600 × 1000 on Compatibility / llvmpipe software OpenGL. | Native composition, camera/input, focused-button Enter/Space, J note folding, work, interrupted-route presentation and integrated save/load. This does not approve production art or real-audio output. |
| Target-hardware Forward+ review | **Open.** | Intended art tier and GPU budget at the target resolution. |
| Resource-pack build and remote CI | **Source-isolated PCK startup passed locally**; the observed remote Ubuntu run is recorded in [VALIDATION](VALIDATION.md). | The named core/content/pack workflow. Linux/Windows executable exports and other platform combinations remain untested. |

The current local full-validation report records p50 dispatch **0.226 ms**, p95 **0.709 ms** and maximum **1.498 ms**, with 1,000 accepted commands spanning 14,818 world minutes on a Linux AMD EPYC 9V74 environment. The benchmark resets every six commands and excludes rendering, assets, audio, save I/O and startup. It is not a sustained-world stress test. Retained evidence is summarized in [VALIDATION](VALIDATION.md); `reports/local/simulation-benchmark.json` is the generated latest-run report, and `artifacts/simulation-benchmark.json` preserves the earlier founding baseline. A new invocation may legitimately differ.

The benchmark's current p95 gate is below 8 ms on its measured runner. The visual target is 1080p at a 95th-percentile frame time below 16.7 ms on a documented desktop reference machine. That GPU target remains a target until measured. Software-rendered validation is valuable for defects, but is not evidence of target-machine frame rate.

Godot's [command-line documentation](https://docs.godotengine.org/en/4.5/tutorials/editor/command_line_tutorial.html) covers headless import, scripted execution and export. [Linux export documentation](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_linux.html) distinguishes the project package from its native executable/template. Every claimed export must be built and exercised, not inferred from a preset file.

## 9. Growth without premature machinery

The next meaningful architecture extensions should answer measured needs:

- Replace the finite A* open-list scan with a heap and cached integer navigation samples if representative route queries exceed their budget.
- Introduce region identity, persistent chunk state and scheduled distant updates when a second region must evolve without being rendered. Define conservation and catch-up semantics before implementing streaming.
- Extract physiology, ecology or interaction rules into focused pure modules when their current functions become difficult to reason about. Do not create a framework for nonexistent systems.
- Consider native GDExtension code only after profiling identifies a costly stable algorithm and an end-to-end test protects its contract.
- Add versioned content data and migrations when authors actually need multiple scenarios and preserved player saves.

A new feature must preserve command validation, deterministic minute ordering, save integrity and honest rendered acceptance. Those contracts are more valuable than a speculative class hierarchy.
