# Endless Survival — development contract

**Current product authority: real-time open-world exploration, accepted 2026-12-08.** The owner's new direction supersedes the founding long-turn interaction model. Read `README.md`, `docs/OPEN_WORLD_PRODUCTION_PLAN.md`, `docs/GAME_BIBLE.md`, `docs/ART_BIBLE.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, and `docs/DECISIONS.md` before changing a system. Historical command-model sections and reports describe earlier revisions; they are not instructions to restore turn-based play.

## Non-negotiable standards

- Preserve the current promise: continuous direct exploration, consequential survival, an independently evolving world, original culture and physically credible craftsmanship. Keep The Sounding's functioning society and geology; do not introduce a default apocalypse, infection, cartoon blocks or provisional assets silently promoted to final art.
- The default `scenes/main.tscn` runs `src/expedition_main.gd`. There is no Enter-to-commit or turn-ending interaction in the expedition. `src/main.gd`, `scenes/legacy_benchmark.tscn` and the historical command tests remain explicit regression tools.
- `src/simulation` owns authoritative state and time. It must not reference scene nodes, input, OS time, rendering or audio. `src/application/fixed_step_clock.gd` converts active frame delivery into bounded 50 ms steps; `Expedition.step` owns the resulting gameplay changes. Twenty fixed ticks represent one active real second; forty represent one world minute. Camera animation and cosmetic shader time never advance gameplay.
- Persist integer millimetre position, subminute tick, active work, exposure/activity accumulators, stamina, wetness, discoveries and the gameplay RNG. Rendering interpolates accepted state. Simulation determinism is qualified to the pinned engine/content baseline, not promised across arbitrary math libraries or platforms.
- `src/content/expedition_world.gd` defines the 512 × 512 m authored region, shared triangle surface, solid footprints, routes and work anchors. Rendering consumes that geography; it cannot invent a different player collision surface. Rendering residency is bounded and is distinct from unloaded-region simulation.
- Weather is a pure seeded sample of saved time. Its actual precipitation drives exposure and catchment as well as presentation. Keep cosmetic random streams independent. Current weather fronts, the pressure plane and whole-minute physiology are explicit approximations, not a full climate, hydraulics or body simulation.
- Preview costs and risks without mutation. `start_action` spends starting supplies once; work progresses on fixed ticks. Movement, cancellation and danger preserve elapsed consequences and withhold unfinished rewards. Finite resources cannot be duplicated by interruption, saving or restoring. Do not reintroduce synchronous legacy `dispatch` into expedition play.
- Manual pause, modal map/journal/guide, focus loss and a frame gap greater than 500 ms stop the clock and clear held input. The driver accepts at most ten steps per frame. Resume has no accumulated wall-clock debt. An ordinary nearby-work panel remains live; communicate that distinction.
- `src/persistence/expedition_store.gd` validates the complete schema-3/content-`rill-basin-expedition-v1` snapshot before replacement and uses `user://rill-expedition.json`. Historical schema-1/2 watches deliberately reject and retain their separate legacy slot. Missing current fields are corruption, not migration defaults. Check JSON numeric coordinates before solid membership; arrays parsed as floats must not bypass integer-coordinate exclusions.
- Keep modules small and dependencies explicit. Typed GDScript first; native extensions only after profiling identifies a concrete bottleneck. Do not add servers, accounts, multiplayer, ECS frameworks or proprietary services without a requirement.
- Pin the engine and tooling. Commit source assets or deterministic generators, importable runtime assets, provenance and meaningful changes together. Do not commit `.godot`, tool downloads, personal saves, credentials or unbounded generated logs.
- Code and original assets remain under the repository's rights policy. Do not grant a license on behalf of the owner or import assets without recorded redistribution rights.

## Working sequence

1. Inspect status and relevant modules. Preserve existing work. Record consequential decisions in `docs/DECISIONS.md`; update the spatial and dependency plan when geography or scope changes.
2. Implement a coherent player interaction including invalid, interrupted, paused and restored paths. Use independent review for clock, collision, resource and save changes.
3. Run `python3 tools/validate.py --godot /path/to/godot`. This includes the expedition core, fixed clock, environment and composition tests alongside historical rules, first-week policies, asset integrity and pack startup. Retained policy tests establish their own rules; they do not establish engaging real-time play.
4. Run `python3 tools/render_expedition.py --godot /path/to/godot` when presentation changes and a native display is available. Inspect the actual opening, dusk, night, rain, ridge and map frames. `tools/render_smoke.py` explicitly exercises the legacy scene and cannot substitute for expedition acceptance.
5. Record renderer, device, resolution, seed, scenario and defects. Headless success is not visual acceptance; software rendering is not a target-GPU performance result. Art must pass the art bible's close-view and motion gates before production promotion.
6. Update the relevant bibles, roadmap and validation record. Distinguish implemented source, observed results, targets and blocked platform checks. Preserve failures and remaining limitations.
7. Commit a coherent increment with an explanatory message. Never claim remote CI, a published build, a particular renderer or an interaction passed unless observed.

## Conventions and gates

- Godot 4.5.1 Standard; one unit = one metre; Y up; north = −Z; asset front = −Z. Expedition position is integer millimetres; the retained two-metre cell is a projection for shared rules.
- Four-space indentation in Python; tabs in GDScript; UTF-8; LF. Explicit preload dependencies for core modules.
- Test behavioral invariants and regressions, not getter boilerplate. Protect equivalent fixed inputs across frame partitions, diagonal speed, collision/water/slope limits, idle progression, pause, exact job duration, cancellation, midminute exposure and midtask save continuation.
- Provisioning/rate changes also run `tests/first_week.gd` through the full validator. Preserve public-command traces and resource accounting, and label them as historical policy simulations rather than human playtests. Changes to expedition tuning need expedition-specific evidence too.
- Schema/content changes require a tested migration or a deliberate documented rejection policy. Invalid portable imports preserve the live expedition and its active task. Never suppress parse/runtime errors to make validation green.
- Initial production target is desktop. Forward+ is the intended advanced art tier; Compatibility is the accessible reference and WebGL 2 fallback. An engine feature being enabled does not establish its visual or performance acceptance.
- The Pages edition exports the same default expedition through the pinned single-threaded Compatibility template. Preserve relative runtime URLs and the browser bridge's five-request allowlist (`save`, `load`, `export`, `import`, `help`). Portable imports use the expedition store's validated restore boundary. Run `tools/export_web.py` after full validation and inspect the actual browser build separately; export success is not browser-play acceptance.
- The current assets, locomotion, two-grazer ecology, acoustic sketch and bounded regional weather remain provisional. The 512 m region is implemented geography, not a finished AAA world or an infinite streaming system.

## Quality authority

The owner's current direction is the product authority. This contract and the bibles evolve with evidence. User instructions override local guidance. Quality targets do not authorize fabricated results or hidden limitations. If a gate fails, record it, improve the relevant system, or retain its explicit provisional status.
