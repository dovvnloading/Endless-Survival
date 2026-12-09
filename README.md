# Endless Survival

### A country borrowed in hours.

**Endless Survival is a directly controlled, real-time exploration and survival game in development.** The Basin Circuit expands the Rill Basin to **1,536 × 1,536 metres: nine times its previous area**, with five districts, 20 destinations and 24 authored routes. Restore public waystations, recover finite field supplies, record four distant benchmarks, and bring the completed survey home to Witness Nine.

The expedition is the default scene. **WASD moves immediately. There is no turn-ending or Enter-to-commit interaction.** The world continues while you walk, stand still, gather, repair, drink or rest. The map, journal, guide and pause menu stop the clock; focus loss also pauses it.

This is a substantial playable systems increment toward the requested production standard. The existing characters, buildings, wildlife and audio remain provisional. Current evidence does not certify AAA art, finished motion, target-hardware performance or a complete open-world game.

**[Current release verification](docs/REALTIME_RELEASE_VALIDATION.md)** · **[Basin expansion](docs/BASIN_EXPANSION.md)** · **[Actual capture gallery](docs/BASIN_GALLERY.md)** · **[Expansion validation](docs/BASIN_EXPANSION_VALIDATION.md)** · **[Production plan](docs/OPEN_WORLD_PRODUCTION_PLAN.md)** · **[Architecture](docs/ARCHITECTURE.md)**

![The ordinary Witness Nine opening with the revised exploration HUD and lower follow camera](docs/media/realtime-opening.png)

Witness Nine at the normal new-game opening: an actual native engine capture from clean source `9b2adf8c2e5ea20430c6672ef677cac23bf1c788`, at 1600 × 1000 in default Quality, Godot 4.5.1 Compatibility, llvmpipe, seed 81733. The [capture report](reports/realtime-hud.json) and [before/after provenance](reports/realtime-hud-provenance.json) record its runtime fingerprint and image hash. This native frame documents the revised interface and camera; the [live build record](docs/REALTIME_RELEASE_VALIDATION.md) separately identifies the published browser revision and its acceptance.

The [earlier expansion gallery](docs/BASIN_GALLERY.md) retains the damaged/restored refuge and four outer landmarks. Its declared distant-position fixtures and [original evidence manifest](reports/basin-minimum-ci.json) remain bound to their own source and runs.

![Coordinate-accurate plan of the expanded Rill Basin](docs/media/expanded-basin-plan.svg)

The plot is generated from the same atlas used by the game. It places all 20 sites and 24 routes within the exact expanded boundary. It is a design diagram, not a game screenshot or a claim that every shortcut is safe.

## Play the expedition

Play the [browser edition](https://dovvnloading.github.io/Endless-Survival/), or run the current expedition from `main` using the commands below. The public site was verified serving source `4b8818037d8fcfd162b024a3c68a06eb96215ff4` after [deployment run 48222609816](https://github.com/dovvnloading/Endless-Survival/actions/runs/48222609816). Its launch screen displays the source revision, and `build-info.json` identifies the exact game payload. The [live build record](docs/REALTIME_RELEASE_VALIDATION.md) separates verified HTTP identity, public-URL CI interaction and the local/cloud limitations; a merged PR alone does not update the site.

```bash
git clone https://github.com/dovvnloading/Endless-Survival.git
cd Endless-Survival
git checkout main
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

Use **M** to open the expedition atlas. Filter destinations, select a site to read its purpose, and track it with a distance and compass bearing. Scroll to zoom and right-drag to pan the chart. Cairn Ridge, the relay, saltmarsh and quarry connect the familiar basin to the Ash Uplands, Glasswash, Reed Sea and Basalt Reach. Discoveries and completed work remain visible when you revisit them.

The **Basin Circuit** asks you to restore four public waystations and record the four outer survey landmarks, then return to the sounding mast to file your report. A waystation costs one recovered fitting and two reed bundles to repair. Restored shelter lets you rest, cook and draw from a finite cistern; the repaired catchment collects actual rain even while you travel elsewhere. Field caches contain real, depleting supplies. Water that exceeds your carrying allowance stays in the cache for a later visit.

The original survival loop remains physical and finite. Recover the cargo fittings, gather reeds, repair the catchment, draw water from its cistern, harvest roots and cook at the refuge. Approach a site and press **B** for its available work, duration, costs and warnings. Inventory shortcuts begin real work immediately. Drink and eat while walking; sprint resumes when consumption finishes. Treatment and work at a site require you to stay in place. Completed work grants its reward once; cancelled work keeps elapsed consequences and items already spent.

Daylight, pressure tides, weather, thirst, food, warmth and clothing saturation advance together. One world minute takes two active real seconds; a full day takes 48 active real minutes. Opening a reading menu pauses this clock. Long stalls also pause it explicitly rather than accumulating unattended time.

Open the pause menu to choose **Quality**, **Balanced**, **Performance** or **Minimum — sun shadows off** graphics. **G** opens that menu from play and cycles the presets while paused. Quality keeps the desktop reference presentation. Balanced and Performance reduce 3D resolution, antialiasing and shadow-map resolution. Minimum uses visibly coarse quarter-resolution 3D, no antialiasing and no sun shadows for software renderers and very slow devices; the world and full-resolution interface remain. Choosing any other preset restores sun shadows. This is a session setting, so a fresh application or browser session starts in Quality. Choose the tier before resuming; changing it does not advance the world.

| Control | Effect |
| --- | --- |
| WASD / arrow keys | Walk relative to the camera. |
| Shift while moving | Sprint while stamina permits. |
| Hold right mouse button and drag | Orbit the follow camera. |
| Mouse wheel / Home | Change camera distance / restore the default camera. |
| E | Begin the nearby site's main work, or read a discovered landmark. |
| B | Open site work. The world continues while this panel is open. |
| X / movement | X cancels any work; movement cancels stationary work. Already spent supplies remain spent. |
| 1 / 2 / 3, or click the quick slots | Drink / eat while walking; dress a wound while stationary. |
| M | Expedition atlas, destination catalog and waypoint; world paused. |
| Mouse wheel / right-drag while the atlas is open | Zoom around the cursor / pan the chart. |
| J / H | Journal / field guide; world paused. |
| Escape | Close the site-work panel, pause, or resume; X cancels a task. |
| G | Open the pause menu from play; cycle graphics presets while paused. |
| F5 / F9 in native build | Save / restore. In the browser, press Escape or Shift + Tab to reveal Save, Load, Export, Import and Fullscreen. |
| F10 / F11 | Hide the interface / mute provisional audio. |
| N after death | Begin a new expedition. |

## Exploration interface

The world fills the browser window during play. A lower follow camera with a 72° field of view looks across continuous distant terrain, with the four outer survey landmarks visible up to 1,250 m. The compact HUD keeps survival levels and quick supplies at the edges; nearby work appears only in reach or while a task is running. The live work panel stays to the side. Map, journal, guide and pause panels adapt to the window and pause the world.

Drinking and eating continue while walking, with exact timed consumption and no extra item spending after a save. Wound treatment and work tied to a place remain stationary. The browser release uses a content-addressed game pack so a new shell cannot silently reuse the old turn-based payload.

## What is implemented

| System | Current behavior |
| --- | --- |
| Continuous traversal | Fixed 20 Hz simulation, millimetre position, normalized camera-relative input, stamina-limited sprint, swept solid/slope/depth checks and terrain-following feet. |
| Regional geography | A bounded **2.359296 km²** basin, five districts, 20 sites and 24 authored routes. The original inner terrain is retained; outer circuits and connecting roads use the same height/collision definition. |
| Destinations and fieldwork | Four restorable waystations, seven finite caches, eight recordable observations and a nine-part return-and-report commission. Camp roofs, water markers, cache seals and survey marks reflect saved progress. |
| Expedition atlas | Terrain-derived chart with zoom, pan, route overlay, filtered site catalog, destination details, progress symbols and tracked distance/bearing. Reading it pauses the world. |
| Terrain and scenery residency | A 5 × 5 terrain window, bounded 3 × 3 scenery window and locally recentered coarse horizon. Immediate coverage precedes detailed replacements; caches have explicit caps. |
| Day and night | Authoritative clock drives sun, moon, sky, stars, ambient light and fog. Loading snaps the environment to saved time. |
| Weather | Seeded, blended clear/overcast/rain/storm/fog fronts; wind, cloud cover and precipitation project into sky, vegetation and rain. The same rain sample affects exposure and collection. |
| Wetness and water | Persistent clothing and ground wetness, drying, depth-aware water coloring, and pressure-tide movement constraints. This is a regional approximation, not fluid simulation. |
| Survival work | Tick-progressed tasks, finite supplies, conserved transfers, interruption, completion feedback, and exact midtask save continuation. |
| Lifecycle | Explicit pause/focus policy, cleared input on resume, bounded catch-up, no offline progression and separate expedition saves. |

These features establish testable relationships between the visible world and its rules. They do not imply enterable buildings, convincing animal motion, physical clouds, fully simulated ecology or production animation. The [production plan](docs/OPEN_WORLD_PRODUCTION_PLAN.md) specifies those later gates and the engineering needed for them.

## Save behavior

The expedition writes schema **4**, content identity `rill-basin-expedition-v2`, to the same explicit native slot `user://rill-expedition.json`. It saves fine position, subminute time, pending exposure, active-work progress, discoveries, survival state, camp repairs/water, remaining cache contents, observations and report completion. Loading validates the complete snapshot before replacing live state. Disk writes stage and atomically replace the slot.

Valid **schema-3 expeditions migrate** through their original frozen geography and integrity rules. Existing position, inventory, elapsed time, RNG, partial exposure and already-started jobs are preserved. New field infrastructure begins in its authored initial state; migration does not invent past rain, rewards or elapsed time. Authentic earlier mid-cook and mid-drink fixtures protect continuation. Missing fields in a schema-4 save still reject as corruption.

Historical schema-1/2 turn-based watches are deliberately rejected by the expedition decoder. Their separate `user://sounding-watch.json` slot remains available to the historical scene. It is unsafe to relabel an old save as an expedition: movement, clock and action contracts changed. No autosave, automatic load or offline catch-up is implied.

The Python launcher isolates development preferences and saves under `tools/.cache/userdata`. In the browser, **Save / Load** use browser-local storage; **Export / Import** transfer a portable expedition file. Import validates before replacing live state and does not overwrite the saved slot until Save is chosen. See [WEB_BUILD](docs/WEB_BUILD.md) for precise behavior and current platform limits.

## Verify and review

```bash
python3 tools/validate.py
python3 tools/render_expedition.py
python3 tools/render_atlas.py
python3 tools/export_web.py
```

The first command verifies original asset integrity, imports resources, runs historical and expedition regression suites, exercises first-week conservation policies, measures the historical command workload, exports a resource pack and launches that pack from an isolated resource root. Expanded checks sweep every route in both directions at three tide levels, cross the full rendering domain, test finite fieldwork and save migration, and attempt the complete Basin Circuit through public movement/actions from normal starting supplies.

Both render commands need a real display or Linux `xvfb-run`. The original scenario exercises input and captures opening, map, dusk, night, rain and ridge views. The atlas gallery captures the full chart, a waystation before and after ordinary timed repair, and four outer landmarks. Its distant positions are explicitly declared fixtures; it does not replace the walking policy. Software-renderer timings are not a target-GPU performance result. Inspect the images independently of the test count.

The web exporter builds a static Compatibility/WebGL 2 edition. `python3 tools/test_expedition_browser.py` then exercises the exported game using optional Playwright and its Chromium installation: real keyboard input, pause/focus, portable downloads/imports and browser-local midtask restoration. See [WEB_BUILD](docs/WEB_BUILD.md) for setup. Structural export and automated software-WebGL interaction do not establish human play, every background-tab path or target-device performance. The [expansion validation record](docs/BASIN_EXPANSION_VALIDATION.md) distinguishes observed results from open acceptance. Earlier [expedition](docs/EXPEDITION_VALIDATION.md), [M1](docs/VALIDATION.md) and [browser](docs/WEB_VALIDATION.md) reports retain their original scope.

### Observed expansion results

Reviewed runtime source **`189da83aa1c997eb733d587a246a4845a3c805b1`** passed the native and actual Minimum-browser gates. The [evidence manifest](reports/basin-minimum-ci.json) records exact checkouts, artifact digests and unchanged report/image copies. The [full local report](reports/basin-expansion-minimum.json) preserves 191 validated input hashes matched to this source.

| Gate | Observed result |
| --- | --- |
| Full local validator | **5,055 expedition checks**, including 103 application/UI checks; 252 historical checks and 10,497 historical first-week invariant observations passed. The 19,494,904-byte pack launched from an isolated resource root. |
| Complete Basin Circuit | **7.624 km walked**, all four waystations restored, all required outer observations and return report completed, eight exact save/restore checkpoints, using ordinary starting supplies and public actions. |
| Native input/render scenario | **63 checks passed**, with six normal captured views reviewed. This scenario uses accelerated fixed-step sequences. |
| Native expanded-world gallery | **49 checks passed; seven actual images reviewed**, at default Quality. Terrain boundaries, scenery distribution, atlas selection and persistent repairs remain coherent after the shader/camera changes. |
| Actual Chromium / software WebGL | **32 checks passed** in public **Minimum** mode on clean PR merge `b6fc3c34`, including movement, pause/focus/stall handling, portable files, actual browser-local save/reload and exact unfinished-task continuation. |

The browser's named post-selection windows averaged **3.67 FPS**, with a **350 ms** maximum gap. The deliberately induced stall is retained separately and correctly paused the game. This establishes the listed functional interactions in that software-renderer environment; it does **not** establish smooth play, Quality browser acceptance or target-hardware frame budgets. Different presets and runners also prevent attributing a measured speedup to the shader changes. All thirteen native Quality frames were reviewed at matching poses, time and weather, with no new rendering defect observed.

The earlier Performance run passed 30 checks, but an [unchanged-source rerun](reports/basin-browser-performance-failure-provenance.json) failed first resume when all 334 sampled settled frames exceeded 500 ms. Both results and the earlier [pre-preset failure](reports/basin-browser-quality-failure.json) retain their own revisions and scope. [ADR-026](docs/DECISIONS.md#adr-026-retain-the-stall-safeguard-and-provide-an-explicit-software-fallback) explains the public Minimum fallback and retained safeguards.

The walking policy retained full health and used **53 shelter rests**. Human pacing, provisioning challenge and uncoached route choice still require review. Current characters, motion, materials, ecology and audio remain provisional.

GitHub Actions runs the machine gates and native rendered scenario, preserves evidence, and builds the browser edition for pull requests and `main`. Pages publication requires an explicit manual dispatch on `main` naming the exact browser-accepted commit; merging does not publish. Native Linux/Windows executable presets still require their matching templates and separate exported-executable reviews.

## Architecture and production authority

| Source or document | Responsibility |
| --- | --- |
| `src/expedition_main.gd`, `src/application/` | Input, focus/pause lifecycle, fixed clock delivery and composition. |
| `src/simulation/expedition.gd`, `fieldwork.gd`, `weather.gd` | Authoritative travel, timed work, field supplies, persistent commission, weather and survival consequences. |
| `src/content/expedition_atlas.gd`, `expedition_world.gd` | Shared site/route/supply data, terrain, structure/scenery records and physical boundaries. |
| `src/content/expedition_world_v1.gd` | Frozen earlier geography validates schema-3 migration and preserves original route exclusions when regenerating scenery. |
| `src/persistence/expedition_store.gd` | Strict versioned snapshots, integrity and transactional restoration. |
| `src/presentation/expedition_*`, `field_map.gd` | Read-only projection, bounded terrain/scenery, atmosphere, camera and field UI. |
| [AGENTS](AGENTS.md), [ARCHITECTURE](docs/ARCHITECTURE.md) | Operating contract and current implementation boundaries. |
| [Production plan](docs/OPEN_WORLD_PRODUCTION_PLAN.md), [ROADMAP](docs/ROADMAP.md) | Spatial scope, file-level execution plan, production sequence and measurable acceptance. |
| [GAME_BIBLE](docs/GAME_BIBLE.md), [ART_BIBLE](docs/ART_BIBLE.md) | World intent, craft standards and provisional-versus-accepted asset status. |
| [DECISIONS](docs/DECISIONS.md), [TECHNICAL_DEBT](docs/TECHNICAL_DEBT.md) | Rationale, known limits and exit conditions. |

The old simulation and `scenes/legacy_benchmark.tscn` remain explicit historical regression tools. They are not the default play flow. The new scene reuses tested survival and provisioning rules without exposing synchronous turn dispatch to the player.

## Next production gates

The next visual gate is a reviewed character/creature and refuge benchmark with believable motion, contact, authored materials and consistent lighting across daylight, darkness and rain. The next gameplay gate is a human expedition session that proves route and provisioning choices remain interesting. Native target-hardware profiling, browser playability beyond the observed functional run, interior affordances, controller/remapping/text scaling, richer environmental audio, ecology and encounters remain open and are sequenced with acceptance gates in the plan. Staffing and schedule estimates depend on measured production throughput.

## Rights

No project-wide reuse license has been selected. Public hosting does not grant a new reuse license. Original asset provenance is recorded in [ASSET_LICENSE](assets/ASSET_LICENSE.md); Noto retains its SIL Open Font License in `assets/fonts/OFL.txt`. The new terrain and environment shaders are original project source. No new third-party asset pack is included.
