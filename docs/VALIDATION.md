# M1 provisioning increment — validation record

> Historical turn-based checkpoint. The default expedition now uses continuous real-time movement and schema-3 saves. See [current expedition validation](EXPEDITION_VALIDATION.md) and [production plan](OPEN_WORLD_PRODUCTION_PLAN.md); results below remain evidence for their original revision only.

**Date:** 2026-12-07. **Engine:** Godot Standard 4.5.1, official build `f62fdbde1`. **Content:** `sounding-basin-v2`. **Save schema:** 2. **Scene:** Witness Nine.

The provisioning increment passes the functional gates below. It gives the existing station a renewable supply loop with finite stores and makes that infrastructure visible. **M1 remains open, and the production visual benchmark is not approved.** The earlier [M0 validation record](VALIDATION_M0.md), reports and captures remain available for comparison.

The subsequent **[browser and preparation pass](WEB_VALIDATION.md)** records the current 252-check core, paired routine comparison, 71-check native integration and Web export/deployment evidence. The tables below preserve this earlier provisioning checkpoint.

## Accepted functional evidence

| Gate | Observed result | Retained evidence |
| --- | --- | --- |
| Core regression | **222 checks, zero failures.** Covers deterministic commands, interruptions, provisioning, rain boundaries, finite capacities, recipe spending, stable critical recovery and historical/current save validation. | [Full validation report](../reports/m1-validation.json), [run log](../reports/m1-validation.log), `tests/test_runner.gd`. |
| First-week policies | **6,448 repeated invariant observations, zero failures**, across 286 accepted commands. Two informed policies survive beyond seven days; a roof-neglect control reaches expected provision failure while alive. | [Complete traces and accounting](../reports/m1-first-week.json), [economy review](M1_ECONOMY.md), `tests/first_week.gd`. |
| Save continuation | Day-three disk checkpoints produce **141 subsequent command/result/full-state comparisons** against uninterrupted references, including saved RNG and journal. | First-week report; historical schema-1 fixture in `tests/fixtures/`. |
| CPU benchmark | **1,000/1,000 accepted commands**, 14,818 world minutes; dispatch p50 **0.308 ms**, p95 **0.651 ms**, maximum **1.347 ms**. | [Simulation report](../reports/m1-simulation.json). |
| Asset integrity | **13 original GLBs, 24 source texture maps, 80,078 source triangles.** Digests, real geometry, bounds, material counts and provenance pass. | Full validation report and `assets/manifest.json`. |
| Imported resources | All 13 models instantiate: **14 mesh nodes, 46 material surfaces, 81 embedded compressed 512×512 textures**, no extracted PNG dependencies. The lantern imports its emissive core and no light node. | [Read-only engine resource inspection](../reports/m1-import-inspection.json). |
| Resource pack | **19,287,384-byte PCK** exported and launched from an empty resource root. | Full validation report; SHA256 `c395e3d6e0dc03beab0ae680ae3404871ab2cb7b0a03c12b66ac62953226acb4`. |
| Native interaction | **55 checks, zero failures**, strict diagnostic scan passed; **183.1 seconds** for the native phase. Includes actual work-button input, repair/cooking/water/food, six-hour rest, rain/night projection, HUD bounds and integrated save/load. | [Native report](../reports/m1-render.json), [engine log](../reports/m1-render.log), [accepted gate run](../reports/m1-render-run.log). |
| Alternate renderer | Forward+ captured the repaired rainy watch through software Vulkan 1.4.305; exit 0, no logged errors. | [Actual viewport](media/m1-witness-nine-forward-plus.png), [engine log](../reports/m1-forward-plus.log). A capture check, not the full interaction suite. |
| Remote automation | The workflow runs import, core, first-week, CPU and isolated-pack gates on each published commit. Match the run's commit to the revision being assessed; its artifact contains run-specific evidence. | [GitHub Actions workflow and runs](https://github.com/dovvnloading/Endless-Survival/actions/workflows/validate.yml). This retained table records the local observations above. |

CPU measurements are from an AMD EPYC 9V74 host with nine logical processors available. The workload resets every six commands and excludes rendering, asset loading, audio, save I/O, startup and regional streaming. It does not establish large-world capacity. The resource-pack check uses the native engine with an exported PCK from a source-isolated root; it does not certify a distributable Linux or Windows executable.

The healthy native sequence finishes at **minute 674, day 2 at 03:24**, with the catchment repaired and **three water in the cistern**. The pointer and gutter assembly agree with that state before and after loading. The subsequent narrow critical-rest correction and its preview warnings are covered by the final core suite. No injured-character motion or injury-specific native interaction acceptance is claimed.

## What the week experiment establishes

| Policy | Time reached | Accepted intents | Observed outcome |
| --- | ---: | ---: | --- |
| Survey first | 10,428 minutes | 129 | Alive, health 1,000; 36 water captured, 33 drawn and consumed. |
| Cargo first | 10,427 minutes | 125 | Alive, health 1,000; 37 water captured, 33 drawn and consumed. |
| Neglect catchment repair | 2,187 minutes | 32 | No carried or stored clean water; hydration 119, health 997, still alive. |

The target horizon is 10,080 minutes. Runs stop after the first complete command crossing it; the overshoot is recorded. These policies use public commands and the ordinary save API without state grants or clock jumps. They are informed automated planners, not untrained human players. The neglect control stops at provision failure; it does not establish death or an inability to repair afterward.

The successful policies each perform **67 maintenance intents**, about **9.25 per simulated day**. Both settle into a safe-refuge routine with full health. That is the main design concern left by this increment: coherent supply accounting is established, but compelling sustained decisions are not. Human first-week playtesting and meaningful alternative pressures are required before increasing content breadth. The full rate budget and all qualifications are in [M1_ECONOMY](M1_ECONOMY.md).

## Actual rendered evidence

These are native game viewports. The neutral inspection is explicitly a developer lighting mode, not an ordinary night scene. [Capture metadata, hashes and presentation fingerprints](../reports/m1-capture-manifest.json) preserve the context.

| Capture | World state and view | Renderer |
| --- | --- | --- |
| [Opening overview](media/m1-witness-nine-low.png) | Minute 0, 16:10, −0.150 m datum; broken catchment, two stored water; normal HUD and camera. | Compatibility / OpenGL. |
| [High-water overview](media/m1-witness-nine-high.png) | Minute 127, 18:17, +1.262 m datum; surveyed and salvaged; normal saved-clock dusk. | Compatibility / OpenGL. |
| [Repaired rainy watch](media/m1-witness-nine-rain.png) | Minute 674, 03:24, +0.425 m datum; repaired gutter, three stored water; rain and normal night lighting. | Compatibility / OpenGL. |
| [Neutral shelter inspection](media/m1-witness-nine-detail.png) | Same validated minute-674 watch and three-water pointer; close camera, HUD hidden, forced daylight, rain/fog hidden. | Compatibility / OpenGL. |
| [Forward+ rainy watch](media/m1-witness-nine-forward-plus.png) | Same minute-674 watch and default camera; normal night/rain state with the advanced atmosphere tier. | Forward+ / Vulkan. |

All captures are **1600×1000**, seed **81733**, on **llvmpipe LLVM 19.1.7 software graphics**. Compatibility uses Mesa 25.0.7-2+deb13u1. Default focus is (−1, 0.8, 1), orthographic size 34 m, azimuth 0.58 rad and elevation 0.73 rad. Detail focus is (−5, 1.8, −3.2), size 18 m, azimuth 0.70 rad and elevation 0.64 rad. Cosmetic rain, ripples and idle motion use presentation time, so exact pixel hashes are evidence of the retained captures, not a deterministic frame promise.

At the minute-127 high-water baseline, the native run reports **294 draw calls** and **334,240 rendered primitives**. Eighty sampled frames have median **906.105 ms** and p95 **1,076.507 ms**. This is roughly one software-rendered frame per second, which is not an acceptable desktop gameplay result. It is a diagnostic baseline and **does not measure a target GPU**. No M1 frame-time target is passed by these numbers.

## Critique, rejection and corrections

The shelter pass improves construction rather than adding unrelated scenery. The gables now close correctly, boards carry directional grain, roof joints and a replacement sheet have plausible boundaries, and the real gutter connects to a supported protected cistern. The level marker is separate from the tank mesh. A mounted lantern replaces an unexplained local warm light.

Intermediate review rejected uniform rust striping and limestone that read as marble. The generator now localizes fastener wear and uses granular, pitted stone. Close neutral inspection shows the lantern, cistern supports, roof joints and physical scale clearly, but regular masonry and repetitive boards remain visible. The closed decorative door still represents an outside shelter interaction; no enterable interior was added.

The first overnight lighting pass hid too much of the ground and channel. Native revisions increased the cool key/fill and reflected light, and slightly reduced rain fog. The accepted provisional image keeps the channel, mast, stakes and refuge readable while preserving the time-of-day distinction. Forward+ produces stronger ground and atmospheric response than Compatibility; that difference is recorded, not treated as established visual parity.

An initial native attempt also exposed a missing imported lantern scene despite its committed source sidecar. The diagnostic gate rejected that run even though its internal interaction assertions passed. Play and rendered-validation launchers now run an incremental import before starting the game. The accepted native run followed that preflight and had no runtime errors.

Final core review found a recovery trap: the old severe-injury rule forced stable sheltered rest to stop after one minute. At 100 health, reaching 150 through 15-minute healing ticks would require hundreds of repeated rest decisions. The fix permits dry, sheltered, non-bleeding rest when health is not worsening. Focused tests verify a six-hour recovery from 100 to 124, interruption under critical bleeding or thirst damage, preservation of ordinary low-needs behavior, and truthful mutation-free previews.

| Art dimension | Current scene score (0–4) | Assessment |
| --- | ---: | --- |
| Composition | 2 | Shelter and exposed work form a coherent place. Distinctive inhabited history and additional meaningful visual evidence remain sparse. |
| Scale and anatomy | 2 | Station fittings have measured scale and plausible attachment. Human deformation, garment construction and grazer anatomy/motion are still provisional. |
| Materials | 2 | Shelter wear and construction improve in close view. Repetition, simplified terrain surfaces and planar water still prevent production approval. |
| Lighting and atmosphere | 2 | Saved-clock dusk/night, rain and a physical refuge light function and have been inspected. Backend parity and target-hardware review remain open. |
| Motion and readability | 2 | Work controls, feedback, storage/repair state and time consequences are exercised. Work animation, animal locomotion, foot IK and a full accessibility review remain absent. |

These scores retain the scene in the art bible's coherent-foundation band. They do not promote the human, grazer or whole environment to approved production art. M1 requires the stronger [Art Bible](ART_BIBLE.md) and [Roadmap](ROADMAP.md) acceptance evidence.

## Reproduce

From the repository root:

```sh
python3 tools/bootstrap.py
python3 tools/validate.py
python3 tools/render_smoke.py
```

The native suite requires a desktop display or configured Xvfb display. Pass `--godot /absolute/path/to/godot` to use the exact pinned editor. Generated work goes to `reports/local/`; accepted milestone observations are retained under `reports/` and `docs/media/`.

For the retained rainy watch:

```sh
/absolute/path/to/godot --path . --audio-driver Dummy --resolution 1600x1000 -- --watch=res://reports/m1-rain-watch.json --capture=/absolute/path/rain.png
```

Add `--detail-view --neutral-light` after `--` for the close neutral inspection. Add `--rendering-method forward_plus` before `--` for the alternate backend. `--watch` validates the whole save and exits with failure if invalid; it does not silently substitute a new game. Capture mode waits twelve process frames, writes the actual viewport and exits. Import first through bootstrap or the validator when launching the engine directly. The retained report watches are automated fixtures, not personal saves.

## Gates still open

M1 needs an observed human first-week session, less repetitive maintenance, meaningful alternatives to the dominant refuge routine, stronger character/creature craft and production environment acceptance. Dynamic weather, persistent drying/wet clothing, social encounters, a complete injury model and regional simulation remain future systems.

No named desktop GPU was available. The 1080p/60 FPS target, complete Forward+ interaction suite, standalone Linux/Windows executable exports, Windows or arm64 bootstrap, macOS, real audio listening, control remapping and comprehensive accessibility remain unobserved. These are explicit gates rather than implied features of the passing tests.
