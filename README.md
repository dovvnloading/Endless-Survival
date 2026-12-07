# Endless Survival

### A country borrowed in hours.

**Endless Survival is a mature, long-turn sandbox survival game in development.** Its first playable foundation is **Witness Nine**, a public sounding station in the Rill Basin. Cold mineral brine rises through the ground on pressure tides. Communities still trade, govern and dispute the country; safe passage is measured in hours. You are one person keeping a neglected watch.

This repository establishes a native game, deterministic simulation, original asset workshop and living design authority. It is an early foundation with an ambitious quality target. It is **not a completed survival game or an approved AAA art benchmark**. Known limitations and failed or pending production gates are part of the project record.

![Witness Nine at the opening low tide, captured from the running game](docs/media/witness-nine-low.png)

Actual native Compatibility game capture, seed 81733. [The same place at high water](docs/media/witness-nine-high.png) · [Closer asset view](docs/media/witness-nine-detail.png) · [Forward+ capture](docs/media/witness-nine-forward-plus.png) · [Measured validation and art critique](docs/VALIDATION.md).

## Play the founding scene

### Requirements

- **Godot 4.5.1 Standard**, exact official build `4.5.1.stable.official.f62fdbde1`. No .NET runtime, asset-store package, account, backend or paid service is required.
- **Python 3.10+** for the standard-library-only development tools.
- A desktop display and OpenGL 3.3-capable driver for the validated Compatibility renderer. Forward+ is an opt-in development tier requiring appropriate hardware; its production acceptance remains pending.
- Blender **4.3.2** only if rebuilding original meshes and texture sources. Import-ready assets are committed.

```bash
git clone https://github.com/dovvnloading/Endless-Survival.git
cd Endless-Survival
python3 tools/bootstrap.py
python3 tools/play.py
```

On Windows, use `python` if `python3` is not available. Bootstrap verifies the official release manifest and archive hashes before extracting the editor. Engine, import data and development-profile saves stay outside tracked source.

If you already have the pinned editor:

```bash
python3 tools/bootstrap.py --godot /absolute/path/to/godot
python3 tools/play.py --godot /absolute/path/to/godot
```

Open the project editor with `python3 tools/play.py --editor`, or import `project.godot` in the pinned Godot editor and press **F5** to run. Native macOS bootstrap/validation automation has not been verified; use the official 4.5.1 macOS editor manually. Automated acquisition supports Linux x86_64/arm64 and Windows x64; only Linux x86_64 has been exercised in the founding validation environment.

For a hardware review of the intended advanced lighting tier:

```bash
python3 tools/play.py --renderer forward_plus
```

Compatibility is the reproducible default. Switching renderers is an experiment, not evidence that the Forward+ art gate has passed.

### Your first watch

Start by choosing **Sounding**. The first selection plans a route to the mast. Review its duration, then press **Enter** to commit. Select the mast again when you arrive to read it. Consider whether you have time to recover the stranded cargo before returning to the gauge-house. Try another watch in which you delay first: the same geography becomes a different decision as the brine rises.

Planning and camera movement are free. Committing an action advances the world minute by minute. The tide, physiology and grazers continue during that time. The simulation does not punish time spent reading the interface or time away from the game.

| Control | Effect |
| --- | --- |
| Left click ground | Preview a route; no time passes. |
| Enter | Commit the selected valid intent. |
| 1 / 2 / 3 / 4 | Select shelter / sounding mast / cargo / reeds; travel if distant, work if nearby. |
| Space | Plan a 15-minute wait. |
| Mouse wheel | Zoom. |
| Middle or right drag | Pan. |
| Q / E | Rotate the camera. |
| F / Home | Center on the surveyor / restore the benchmark camera. |
| Escape | Cancel the plan without spending time. |
| J / H | Fold field notes / open the field guide. |
| Tab | Move keyboard focus between interface controls. |
| F5 / F9 | Save / restore the recorded watch while the game is running. |
| M / F10 | Mute sound / hide the interface. |
| N after death | Begin a new watch. |

The action panel also offers waiting, drinking and dressing a wound. Actions report their costs and invalidity before commitment. Surveying takes 10 minutes; salvage 20; gathering reeds 15; sheltered rest 30; drinking 2; dressing a wound 5. Movement cost follows distance and ascent. If conditions interrupt work, elapsed consequences and consumed supplies remain; unfinished work does not grant completion rewards.

### Save behavior

The game uses one explicit watch slot, `user://sounding-watch.json`. F5 replaces that slot through a validated staging write and atomic rename; F9 validates the entire envelope before replacing live state. There is no automatic load, autosave or offline time advancement in this foundation.

The Python launcher uses a project-local development profile. On Linux its save is under `tools/.cache/userdata/godot/app_userdata/Endless Survival/`; on Windows under `tools/.cache/userdata/Godot/app_userdata/Endless Survival/`. Launching directly from the Godot editor uses that editor's normal OS user-data directory instead. Do not delete your selected profile if you want to keep its watch. Save schema 1 rejects incompatible schemas and content revisions. The current `sounding-basin-v2` terrain deliberately rejects saves from the first `sounding-basin-v1` checkpoint; migrations are future work.

## What is established

- Native 3D orthographic presentation with pan, orbit and zoom; continuous terrain and physical elevation shared with navigation; changing water height and wet ground response.
- An original gauge-house, sounding mast, cargo, geological forms, reeds, tree, surveyor and grazer; embedded PBR maps, meter-scale provenance and reproducible Blender source. The surveyor has an original rig with idle/walk clips.
- Integer-minute command resolution, deterministic A*, persistent RNG, a 240-minute pressure tide, exposure, cold, hydration, fatigue, bleeding, health, shelter effects, finite supplies and autonomous grazer relocation.
- Preview/commit interaction, field notes, forecast discovery, safe failure paths, strict save/load validation and a bounded state journal.
- Headless behavioral tests, a CPU simulation benchmark, asset integrity gates, standalone resource-pack validation and an actual rendered interaction smoke procedure.
- Original procedural ambient/feedback audio as a provisional acoustic sketch. Automated visual runs use a Dummy audio driver and do not establish listening quality.

The seed and content are fixed for this benchmark. It is a deliberately small authored place, with roughly 66 × 58 m of logical ground and surrounding decorative geography. It is not a procedural infinite world.

## Validate and reproduce

```bash
# Import/parse, asset integrity, simulation regressions, CPU benchmark,
# export a data pack, and launch that pack from an empty resource root.
python3 tools/validate.py

# Actual native rendering and injected input; requires a working display.
python3 tools/render_smoke.py

# Asset hashes, provenance, real GLB geometry and declared bounds only.
python3 tools/validate.py --assets-only

# Rebuild original art sources; ordinary play does not require Blender.
blender --background --factory-startup --python tools/generate_assets.py
```

All engine-facing tools accept `--godot /absolute/path/to/godot`. Machine-readable reports and logs go to `reports/local/`. `render_smoke.py` captures low and high water, injects mouse/keyboard input, exercises survey/salvage/rest, verifies integrated save/load, and records the renderer, device, resolution and frame distribution. A headless test does not substitute for viewing those images.

The validation pack is `build/EndlessSurvival.pck`. Successful [GitHub Actions runs](https://github.com/dovvnloading/Endless-Survival/actions/workflows/validate.yml) attach that pack and their validation evidence. Run the pack with the matching Standard engine:

```bash
/absolute/path/to/godot --main-pack /absolute/path/to/EndlessSurvival.pck
```

Native Linux/Windows export presets are present. A distributable executable also needs the official matching export templates and a separate exported-build review; the resource-pack gate does not claim those executable exports have been exercised.

GitHub Actions runs the same content/core/pack gates, with checksum-pinned tooling and immutable action references. Art acceptance and target-GPU profiling require separate evidence. See [validation evidence](docs/VALIDATION.md) for the observed run, renderer and limitations.

## Architecture at a glance

| Boundary | Responsibility |
| --- | --- |
| `src/simulation/` | Authoritative command validation, integer time, physiology, ecology and routing. No scene/input/audio dependencies. |
| `src/content/` | Shared terrain, world constants, sites and collision footprint. |
| `src/persistence/` | Versioned envelopes, strict validation, integrity and atomic save replacement. |
| `src/presentation/` | Terrain/asset projection, animation, camera, UI and audio. Reads state and emits intent. |
| `src/main.gd` | Composition, input orchestration and integrated rendered smoke scenario. |
| `assets/`, `tools/generate_assets.py` | Import-ready art, editable deterministic recipe, material sources and provenance. |
| `tests/`, `tools/`, `.github/workflows/` | Regression evidence, reproducible workspace and build gates. |

Read [ARCHITECTURE](docs/ARCHITECTURE.md) before changing those boundaries. Native optimization, region streaming and additional infrastructure must follow a measured need.

## Living authority

| Document | Purpose |
| --- | --- |
| [AGENTS.md](AGENTS.md) | Operating contract for people and future coding agents. |
| [GAME_BIBLE](docs/GAME_BIBLE.md) | Vision, four premise candidates, selected culture, world rules and system intent. |
| [ART_BIBLE](docs/ART_BIBLE.md) | Craft standards, scale, materials, hybrid terrain and measurable review gates. |
| [ARCHITECTURE](docs/ARCHITECTURE.md) | Dependencies, interfaces, state and technical constraints. |
| [ROADMAP](docs/ROADMAP.md) | Milestones, dependencies and acceptance criteria. |
| [DECISIONS](docs/DECISIONS.md) | Consequential choices, evidence and rejected alternatives. |
| [TECHNICAL_DEBT](docs/TECHNICAL_DEBT.md) | Tracked limitations with exit conditions. |
| [VALIDATION](docs/VALIDATION.md) | What was actually exercised and observed. |

## Current limits and next gate

The founding scene proves a command loop and a place. Clean water is finite; an indefinite food/water economy is not implemented. Stress is recorded but does not yet affect perception or decisions. Combat, human encounters, crafting, regional streaming, weather simulation and a complete injury model are future systems. Grazers have no locomotion rig or predation behavior. Character deformation, work animations, localized material wear, depth/reflection treatment and accessibility all need further work.

The next milestone must earn a production visual benchmark and a sustainable survival loop before expanding the map. The ambitious target is enforced through evidence and rejection, not by describing foundation assets as finished.

## Rights

No project-wide reuse license has been selected. Do not assume that public hosting grants permission to redistribute code or artwork. Original asset provenance and limitations are recorded in [ASSET_LICENSE](assets/ASSET_LICENSE.md); the bundled Noto font retains its SIL Open Font License in `assets/fonts/OFL.txt`. Godot and other tools retain their own licenses. No third-party asset pack is used.
