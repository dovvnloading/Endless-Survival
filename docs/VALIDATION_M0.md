# Founding validation record

**Historical M0 checkpoint.** The current pass is recorded in [VALIDATION](VALIDATION.md). Numbers and images below describe the founding revision and are retained for comparison.

**Date:** 2026-12-07. **Engine:** Godot Standard 4.5.1, official build `f62fdbde1`. **Content:** `sounding-basin-v2`. **Scene:** Witness Nine, seed 81733.

The functional foundation passes the checks below. **The production visual benchmark is not approved.** This record distinguishes executable evidence, actual rendered review and targets that still need to be earned.

## Accepted functional evidence

| Gate | Observed result | Evidence |
| --- | --- | --- |
| Core regression | **126 checks, zero failures.** | `tests/test_runner.gd`; [full validation report](../reports/validation-final.json). |
| CPU benchmark | **1,000/1,000 accepted commands**, 14,818 simulated minutes; dispatch p50 **0.226 ms**, p95 **0.709 ms**, maximum **1.498 ms**. | [Simulation report](../reports/simulation-final.json). |
| Asset integrity | 10 original GLBs, 24 source texture maps, 66,272 source triangles. Digests, geometry, bounds, material counts and provenance passed. | `assets/manifest.json`; full validation report. |
| Embedded textures | 66 loaded 512×512 `PortableCompressedTexture2D` resources; no external extracted PNG dependencies after the pinned import. | Engine resource inspection and committed `.glb.import` settings. |
| Resource pack | **16,120,116-byte PCK** exported and launched from an empty resource root. | SHA256 `133ebb572ee7acfaf46fce987fc0896bda17bdb1ab2f2873c13c2a27a0c9f8d3`; full validation report. |
| Native integration | **24 rendered checks, zero failures.** Includes real scene/rig loading, camera without time, mouse route selection, Enter commitment, survey, salvage, sheltered rest, save/load continuation, focused-button Enter/Space, J note folding and a movement interruption at the origin. | [Native render report](../reports/render-final.json); `tools/render_smoke.py`. |
| Alternate renderer | Forward+ initialized through software Vulkan 1.4.305 and captured the scene; exit 0, no logged errors. | [Forward+ evidence](../reports/forward-plus-render.json) and [actual viewport](media/witness-nine-forward-plus.png). This is a capture check, not the complete interaction suite. |
| Fresh remote environment | The first published checkpoint passed pinned-engine bootstrap, content validation, 126 regressions, CPU benchmark, pack export and isolated pack startup on Ubuntu 24.04. | [Inspected GitHub Actions run](https://github.com/dovvnloading/Endless-Survival/actions/runs/47907594364), commit `0e6a623e50b9e1199df76d969843ce5c0d8a388a`. Inspect the [workflow](https://github.com/dovvnloading/Endless-Survival/actions/workflows/validate.yml) for each subsequent commit's result. |

CPU measurements are from an AMD EPYC 9V74 host with nine logical processors available. The workload resets every six commands and includes command validation, pathfinding, minute ticks, physiology, ecology and journal completion. It excludes rendering, imports, sound, file I/O and regional streaming. These numbers do not establish large-world capacity.

The pack check uses the native engine with a PCK from a source-isolated working directory. It verifies that resource imports and packing are sufficient to start the game. **It does not certify a standalone Linux or Windows executable export.**

## Actual rendered evidence

All four images below come from the native game viewport. None is an illustration, offline asset render or predicted appearance.

| Capture | World state and view | Renderer |
| --- | --- | --- |
| [Low-water overview](media/witness-nine-low.png) | Minute 0; 16:10; −0.150 m brine datum. Default camera. | Compatibility / OpenGL / llvmpipe. |
| [High-water overview](media/witness-nine-high.png) | Minute 127; 18:17; +1.262 m datum. The same scene after committed actions. | Compatibility / OpenGL / llvmpipe. |
| [Close inspection](media/witness-nine-detail.png) | Minute 0; HUD hidden; station, mast, surveyor and ground contact. | Compatibility / OpenGL / llvmpipe. |
| [Forward+ overview](media/witness-nine-forward-plus.png) | Minute 0; default camera; volumetric fog density 0.0025 after rejecting an excessive fog pass. | Forward+ / Vulkan / llvmpipe. |

The captures are 1600×1000, seed 81733, on Mesa 25.0.7 / llvmpipe LLVM 19.1.7 software graphics. Default camera focus is (−1, 0.8, 1), orthographic size 34 m, azimuth 0.58 rad and elevation 0.73 rad. The close inspection uses focus (−5, 1.8, −3.2), size 18 m, azimuth 0.70 rad and elevation 0.64 rad. Cosmetic ripples and idle animation use presentation time, so their exact phase is not a deterministic screenshot promise.

The final Compatibility run reports **221 draw calls** and **309,282 rendered primitives** at high water. Across 80 sampled frames, median frame time was **901.640 ms** and p95 was **1,042.234 ms**. This is approximately one frame per second in software and **is not an acceptable gameplay frame rate or a target-GPU measurement**. The sample establishes a diagnostic baseline and exposed visible/input defects; it cannot establish the desktop performance budget.

The original integrated reports remain in [render-baseline.json](../reports/render-baseline.json) and [simulation-baseline.json](../reports/simulation-baseline.json). They are historical observations, not the current acceptance numbers.

## Critique and changes made

The first scene was rejected as the visual benchmark: pale terrain deposits and a broad sage light/fog wash flattened the material hierarchy. The next pass reduced mineral noise and pale vegetation, separated soil from stone, added a localized warm refuge light and established a background ridge. Close asset review rejected a toy-like surveyor; the generator was revised with continuous sleeves, a protective hood and more deliberate limb proportions.

The next native review exposed insufficient terrain relief and graphic planar water. Content v2 adds visible northwest shelves to the **shared simulation/render height field**, and water coloration now samples that exact field for depth. Both solid outcrop footprints are represented in navigation. Movement presentation samples the continuous ground surface between logical cells. A close render exposed diagonal ground striping; shadow bias and excessive shader detail frequency were corrected, then the scene was captured again.

The first actual Forward+ render was too foggy. Its volumetric density was reduced from 0.009 to 0.0025 and a second native capture was inspected. A restrained procedural sky now supplies environment reflections, while the authored background and diffuse ambient colors remain separate. Grass uses actual blade normals, darker material, seeded patches and slope filtering instead of an evenly scattered bright field. Switching backends did not automatically solve material or asset quality.

| Art dimension | Current score (0–4) | Review |
| --- | --- | --- |
| Composition | 2 | Station, mast, cargo and the changing shore communicate the initial loop. The scene still lacks a sufficiently rich, distinctive environmental story. |
| Scale and anatomy | 2 | Measured scale and revised human silhouette are usable for interaction. Production anatomy, garment construction and deformation are not approved. |
| Materials | 2 | Original embedded PBR maps, wet ground and depth-sensitive brine function. Repeated procedural wear and overly simple water remain visible. |
| Lighting and atmosphere | 2 | Warm refuge contrast and terrain readability improved; both renderers produced real images. Target-hardware lighting and stable visual parity remain open. |
| Motion and interaction readability | 2 | Input and elapsed-time consequences are exercised. Work animations, foot IK, animal locomotion and close deformation quality remain unimplemented. |

These are **foundation assets, not approved production art**. M1 requires a new review against the measurable criteria in [ART_BIBLE.md](ART_BIBLE.md) and [ROADMAP.md](ROADMAP.md). Do not expand content volume to avoid resolving these shortcomings.

## Behavioral defects closed during integration

- Movement applies the deepest water encountered within each minute, preventing a dry endpoint from concealing a wet crossing.
- Interrupted movement animates only the route prefix actually reached. An interruption at the origin performs no visual crossing.
- Enter commits a selected plan even when a landmark button has GUI focus.
- Space plans a wait without activating the focused Commit button or changing state. J folds field notes while Tab remains available for focus navigation.
- Actor presentation follows the shared continuous ground height during movement, rather than interpolating only endpoint elevation.
- Dummy-audio sessions skip playback and release streams cleanly. This removes the observed headless exit leak; it does not establish listening quality.

## Reproduce the evidence

From the repository root:

```sh
python3 tools/bootstrap.py
python3 tools/validate.py
python3 tools/render_smoke.py
```

The rendered suite needs a real desktop display or a configured Xvfb display. An explicit engine can be passed with `--godot /absolute/path/to/Godot`. Reports under `reports/local/` are generated working evidence; accepted observations are copied into `reports/` and `docs/media/` at review checkpoints. The validation tool does not grant art approval.

For individual captures, launch the pinned engine with `--path . --resolution 1600x1000 -- --capture=/absolute/path/capture.png`. Add `--detail-view` after `--` for the close inspection. Add `--rendering-method forward_plus` **before** `--` to inspect that backend. Capture mode waits twelve process frames and exits. Use `--audio-driver Dummy` when no audio device exists.

The founding sandbox needed an isolated software display with temporary keymap output relocated into the writable workspace. Software Vulkan came from the exact Debian package and digest recorded in the Forward+ evidence. No engine source or game rules were changed to accommodate that display setup.

## Gates still open

The target is 60 FPS at 1920×1080 on a named midrange desktop GPU, with budgets in the architecture/art bible. No such GPU was available. Standalone Linux/Windows exports, Windows bootstrap, Linux arm64 bootstrap, macOS, real audio listening, complete Forward+ interaction validation and target-GPU performance remain unobserved.

The current scene has finite provisioning. It does not yet establish sustainable indefinite survival, human social simulation, combat, a complete injury model, regional streaming or a finished animation/sound pipeline. Those are roadmap work, not implied features of the passing founding checks.
