# Endless Survival — development contract

Read `README.md`, `docs/GAME_BIBLE.md`, `docs/ART_BIBLE.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`, and `docs/DECISIONS.md` before changing a system. They describe a living production direction, not a claim that the entire game exists.

## Non-negotiable standards

- Preserve the founding directive: mature systemic survival, consequential long turns, independent world evolution, original culture, and physically credible voxel-inspired craftsmanship. No default apocalypse, infection, cartoon blocks, or placeholder assets silently promoted to final art.
- Implement one coherent playable environment before multiplying features. An engine feature is not a shipped game feature. Mark experiments, incomplete work, and untested paths explicitly.
- `src/simulation` owns authoritative state and time. It must not reference scene nodes, input, wall-clock time, rendering, or audio. Use integer minutes and integer state units, deterministic stable iteration, explicit commands, persisted RNG, and bounded logs. Camera, planning, frame rate, and sound never advance time.
- `src/content` defines geography and data. Rendering consumes that geography; it must not invent a different collision surface. `src/persistence` validates complete snapshots before state replacement. Presentation cannot mutate state directly.
- Preview costs and risks; reject invalid actions without mutation. Interrupt dangerous long actions at minute boundaries. Never award a completed task's reward after interruption. Never undo elapsed consequences.
- Keep modules small and dependency direction explicit. Typed GDScript first; native extensions only after measured profiling establishes a bottleneck. Do not introduce servers, accounts, multiplayer, ECS frameworks, or proprietary services without a concrete requirement.
- Pin the engine and tooling. Commit source assets or deterministic generators, importable runtime assets, provenance, and meaningful changes together. Do not commit `.godot`, tool downloads, personal saves, credentials, or unbounded generated logs.
- Code and all original assets remain under the repository's rights policy. Do not grant a license on behalf of the owner or import assets without recorded redistribution rights.

## Working sequence

1. Inspect status and relevant modules. Preserve existing work. Document consequential choices in `docs/DECISIONS.md`.
2. Implement the smallest complete interaction, including invalid and interrupted paths.
3. Run `python3 tools/validate.py --godot /path/to/godot`. Run the rendered smoke procedure when presentation changes. Headless success is not visual acceptance.
4. Inspect actual engine screenshots at benchmark and close views. Record renderer, resolution, seed, and defects. Production art passes the art bible's gate; appealing concept images do not count as game evidence.
5. Update the relevant bible, roadmap, and validation report. Distinguish measured results from targets. Keep hardware and software rendering timings separate.
6. Commit a coherent increment with an explanatory message. Never claim remote CI, exported platforms, or interactions passed unless observed.

## Conventions

- Godot 4.5.1 Standard; 1 unit = 1 meter; Y up; asset front = -Z; integer cell pairs are `[x, z]`.
- Four-space indentation in Python; tabs in GDScript; UTF-8; LF. Explicit preload dependencies for core modules.
- Test behavioral invariants and regressions, not getter boilerplate. Changes to save schema require a migration or a deliberate rejection policy and tests.
- Provisioning/rate changes also run `tests/first_week.gd` through the full validator. Preserve public-command traces and resource accounting; label policy simulations separately from human playtests. New fields cannot be defaulted silently in a damaged current-schema save.
- Keep public interfaces documented near their definitions. Fail clearly on corrupt content or incompatible saves. Do not suppress parse or runtime errors to make validation green.
- Initial release target is desktop. Forward+ is the intended art renderer; Compatibility is the accessible reference fallback. Every screenshot must identify which was actually used.
- The Pages edition is a static, single-threaded Compatibility export of the same game. Preserve native behavior, relative runtime URLs and the browser bridge's five-request allowlist. Run `tools/export_web.py` after full validation; inspect the live browser after publishing. Export success is not browser-play acceptance. Portable imports use `SaveStore.restore_text`; invalid files must preserve both live state and the selected plan.

## Quality authority

The founding directive is the product authority. This contract and the bibles may evolve with evidence. User instructions override local guidance. Quality targets do not authorize fabricating results or hiding limitations. If a gate fails, record it, improve the asset/system, or retain its explicit provisional status.
