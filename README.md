# Endless Survival

### A country borrowed in hours.

**Endless Survival is now a directly controlled, real-time exploration and survival game in development.** Walk through a 512 × 512 metre region of the Rill Basin, follow the high ground, watch daylight and weather change, and return to Witness Nine before exposure and dwindling provisions make the journey harder.

The expedition is the default scene. **WASD moves immediately. There is no turn-ending or Enter-to-commit interaction.** The world continues while you walk, stand still, gather, repair, drink or rest. The map, journal, guide and pause menu stop the clock; focus loss also pauses it.

This is a substantial playable systems increment toward the requested production standard. The existing characters, buildings, wildlife and audio remain provisional. Current evidence does not certify AAA art, finished motion, target-hardware performance or a complete open-world game.

**[Production plan](docs/OPEN_WORLD_PRODUCTION_PLAN.md)** · **[Spatial plot](docs/media/rill-basin-expedition-plan.svg)** · **[Expedition validation](docs/EXPEDITION_VALIDATION.md)** · **[Architecture](docs/ARCHITECTURE.md)**

![Actual real-time expedition opening at Witness Nine](docs/media/expedition-opening.png)

The current opening at Witness Nine: an actual native engine capture at 1600 × 1000, using Godot 4.5.1 Compatibility on software OpenGL, seed 81733, day 1 at 16:10. The [capture manifest](reports/expedition-render.json) records the image hash, scene state, camera and renderer. The [validation record](docs/EXPEDITION_VALIDATION.md) includes the reviewed scenes, corrections and remaining art, hardware and browser acceptance work.

![Coordinate-accurate plan of the Rill Basin expedition](docs/media/rill-basin-expedition-plan.svg)

The plot places the eight sites, four authored outward routes, exact region extent and station footprint. Its dashed western connection is proposed and remains outside the verified routes. It is a design diagram, not a game screenshot.

## Play the expedition

The current work lives on `codex/realtime-open-world` until integrated. The existing [public Pages site](https://dovvnloading.github.io/Endless-Survival/) follows `main`; a branch or pull-request build does not update it.

```bash
git clone https://github.com/dovvnloading/Endless-Survival.git
cd Endless-Survival
git checkout codex/realtime-open-world
python3 tools/bootstrap.py
python3 tools/play.py
```

### Requirements

- **Godot 4.5.1 Standard**, exact official build `4.5.1.stable.official.f62fdbde1`. Bootstrap acquires and verifies it. No .NET runtime, asset-store package, backend or paid service is needed.
- **Python 3.10+** for the standard-library development tools. On Windows, use `python` when `python3` is unavailable.
- A desktop display and OpenGL 3.3-capable driver for the default Compatibility renderer. Forward+ is available for development with `python3 tools/play.py --renderer forward_plus`; its production and hardware acceptance remains open.
- Blender **4.3.2** only to rebuild the existing original asset recipe. Import-ready models are committed.

For an existing pinned editor, pass `--godot /absolute/path/to/godot` to the tools. `python3 tools/play.py --editor` opens the project editor. Bootstrap supports Linux x86_64/arm64 and Windows x64 acquisition; the exercised automated environment is Linux x86_64. Other platforms need their own acceptance runs.

### Your first expedition

You begin beside Witness Nine at 16:10 with carried provisions. Walk to the sounding mast and press **E** to read it. Surveying takes 20 active real seconds at the current clock scale. You can look around while the task proceeds; moving or pressing **X** stops it.

Use **M** to inspect the terrain-derived field map. Select a waypoint, return to the world and follow the compass bearing. Cairn Ridge lies northwest, the relay northeast, the saltmarsh southeast and the quarry southwest. Their authored approach routes are approximately 169–184 metres long. Discoveries are recorded as you reach them; the distant sites currently provide exploration and orientation, with additional work and encounters planned.

The original survival loop remains physical and finite. Recover the cargo fittings, gather reeds, repair the catchment, draw water from its cistern, harvest roots and cook at the refuge. Approach a site and press **B** for its available work, duration, costs and warnings. Inventory shortcuts begin real work immediately. Completed work grants its reward once; cancelled work keeps elapsed consequences and items already spent.

Daylight, pressure tides, weather, thirst, food, warmth and clothing saturation advance together. One world minute takes two active real seconds; a full day takes 48 active real minutes. Opening a reading menu pauses this clock. Long stalls also pause it explicitly rather than accumulating unattended time.

| Control | Effect |
| --- | --- |
| WASD / arrow keys | Walk relative to the camera. |
| Shift while moving | Sprint while stamina permits. |
| Hold right mouse button and drag | Orbit the follow camera. |
| Mouse wheel / Home | Change camera distance / restore the default camera. |
| E | Begin the nearby site's main work, or read a discovered landmark. |
| B | Open site work. The world continues while this panel is open. |
| X / movement | Cancel active work; already spent supplies remain spent. |
| 1 / 2 / 3 | Drink / eat / dress a wound. |
| M | Field map and waypoint; world paused. |
| J / H | Journal / field guide; world paused. |
| Escape | Close site work, pause, or resume. |
| F5 / F9 in native build | Save / restore the expedition. Browser builds use the page controls. |
| F10 / F11 | Hide the interface / mute provisional audio. |
| N after death | Begin a new expedition. |

## What is implemented

| System | Current behavior |
| --- | --- |
| Continuous traversal | Fixed 20 Hz simulation, millimetre position, normalized camera-relative input, stamina-limited sprint, swept solid/slope/depth checks and terrain-following feet. |
| Regional geography | A bounded 0.262144 km² authored region, eight sites, four verified outward routes, a shared height/collision definition, and a terrain-derived navigation map. |
| Terrain and scenery residency | A 5 × 5 terrain window with near detail, coarse outer coverage and a horizon; a bounded 3 × 3 scenery window. New coverage exists before its detailed replacement is queued. |
| Day and night | Authoritative clock drives sun, moon, sky, stars, ambient light and fog. Loading snaps the environment to saved time. |
| Weather | Seeded, blended clear/overcast/rain/storm/fog fronts; wind, cloud cover and precipitation project into sky, vegetation and rain. The same rain sample affects exposure and collection. |
| Wetness and water | Persistent clothing and ground wetness, drying, depth-aware water coloring, and pressure-tide movement constraints. This is a regional approximation, not fluid simulation. |
| Survival work | Tick-progressed tasks, finite supplies, conserved transfers, interruption, completion feedback, and exact midtask save continuation. |
| Lifecycle | Explicit pause/focus policy, cleared input on resume, bounded catch-up, no offline progression and separate expedition saves. |

These features establish testable relationships between the visible world and its rules. They do not imply enterable buildings, convincing animal motion, physical clouds, fully simulated ecology or production animation. The [production plan](docs/OPEN_WORLD_PRODUCTION_PLAN.md) specifies those later gates and the engineering needed for them.

## Save behavior

The expedition uses schema **3**, content identity `rill-basin-expedition-v1`, and the explicit native slot `user://rill-expedition.json`. It saves fine position, subminute time, pending exposure, active-work progress, discoveries, stamina, saturation and the inherited survival state. Loading validates the complete snapshot before replacing live state. Disk writes stage and atomically replace the slot.

Historical schema-1/2 turn-based watches are deliberately rejected by the expedition decoder. Their separate `user://sounding-watch.json` slot remains available to the historical scene. It is unsafe to relabel an old save as an expedition: movement, clock and action contracts changed. No autosave, automatic load or offline catch-up is implied.

The Python launcher isolates development preferences and saves under `tools/.cache/userdata`. In the browser, **Save / Load** use browser-local storage; **Export / Import** transfer a portable expedition file. Import validates before replacing live state and does not overwrite the saved slot until Save is chosen. See [WEB_BUILD](docs/WEB_BUILD.md) for precise behavior and current platform limits.

## Verify and review

```bash
python3 tools/validate.py
python3 tools/render_expedition.py
python3 tools/export_web.py
```

The first command verifies original asset integrity, imports resources, runs historical and expedition regression suites, exercises first-week conservation policies, measures the historical command workload, exports a resource pack and launches that pack from an isolated resource root. The expedition checks cover time delivery, movement, weather, exposure, jobs, strict saves, world geometry and actual application input.

The second command needs a real display or Linux `xvfb-run`. It runs the default scene with an actual renderer, injects input, delivers declared accelerated fixed-step scenarios, and writes opening, map, dusk, night, rain and ridge PNGs alongside a machine-readable report. Its software-runner frame times are not a target-GPU performance result. Inspect the images independently of the test count.

The web exporter builds a static Compatibility/WebGL 2 edition. Structural export success does not establish browser interaction, background-tab behavior or portable-file transfer. The [current expedition validation record](docs/EXPEDITION_VALIDATION.md) distinguishes completed checks from remaining acceptance. Earlier [M1](docs/VALIDATION.md) and [browser](docs/WEB_VALIDATION.md) reports describe the historical turn-based revision.

GitHub Actions runs the machine gates and native rendered scenario, preserves evidence, and builds the browser edition for pull requests and `main`. Pages publication requires an explicit manual dispatch on `main` naming the exact browser-accepted commit; merging does not publish. Native Linux/Windows executable presets still require their matching templates and separate exported-executable reviews.

## Architecture and production authority

| Source or document | Responsibility |
| --- | --- |
| `src/expedition_main.gd`, `src/application/` | Input, focus/pause lifecycle, fixed clock delivery and composition. |
| `src/simulation/expedition.gd`, `weather.gd` | Authoritative continuous travel, work, time, weather and survival consequences. |
| `src/content/expedition_world.gd` | Shared terrain, sites, routes, scenery records and physical boundaries. |
| `src/persistence/expedition_store.gd` | Strict versioned snapshots, integrity and transactional restoration. |
| `src/presentation/expedition_*`, `field_map.gd` | Read-only projection, bounded terrain/scenery, atmosphere, camera and field UI. |
| [AGENTS](AGENTS.md), [ARCHITECTURE](docs/ARCHITECTURE.md) | Operating contract and current implementation boundaries. |
| [Production plan](docs/OPEN_WORLD_PRODUCTION_PLAN.md), [ROADMAP](docs/ROADMAP.md) | Spatial scope, file-level execution plan, production sequence and measurable acceptance. |
| [GAME_BIBLE](docs/GAME_BIBLE.md), [ART_BIBLE](docs/ART_BIBLE.md) | World intent, craft standards and provisional-versus-accepted asset status. |
| [DECISIONS](docs/DECISIONS.md), [TECHNICAL_DEBT](docs/TECHNICAL_DEBT.md) | Rationale, known limits and exit conditions. |

The old simulation and `scenes/legacy_benchmark.tscn` remain explicit historical regression tools. They are not the default play flow. The new scene reuses tested survival and provisioning rules without exposing synchronous turn dispatch to the player.

## Next production gates

The next visual gate is a reviewed character/creature and refuge benchmark with believable motion, contact, authored materials and consistent lighting across daylight, darkness and rain. The next gameplay gate is a human expedition session that proves route and provisioning choices remain interesting. Native target-hardware profiling, actual browser acceptance, interior affordances, controller/remapping/text scaling, richer environmental audio, ecology and encounters remain open and are sequenced with acceptance gates in the plan. Staffing and schedule estimates depend on measured production throughput.

## Rights

No project-wide reuse license has been selected. Public hosting does not grant a new reuse license. Original asset provenance is recorded in [ASSET_LICENSE](assets/ASSET_LICENSE.md); Noto retains its SIL Open Font License in `assets/fonts/OFL.txt`. The new terrain and environment shaders are original project source. No new third-party asset pack is included.
