# Founding validation record

Date: 2026-12-07. Engine: Godot Standard 4.5.1, official build `f62fdbde1`. Scene: Witness Nine, seed 81733. This record separates executable evidence, actual rendered review and unearned production targets.

## First integrated baseline

| Gate | Observed result |
| --- | --- |
| Core regression | 126 checks, zero failures. |
| CPU benchmark | 1,000/1,000 accepted commands; 14,818 simulated minutes. Latest pre-polish run: p50 0.203 ms, p95 0.577 ms. |
| Asset integrity | 10 original GLBs, 24 source texture maps, 66,272 source triangles. SHA256, geometry, bounds, material counts and provenance passed. |
| Embedded textures | 66 loaded 512×512 `PortableCompressedTexture2D` resources; no external extracted PNG dependencies after pinned import. |
| Resource pack | 16,114,884-byte PCK exported and launched from an empty resource root. This verifies no source fallback; it does not certify a native executable export. |
| Native integration | 18 rendered checks, zero failures: scene/rig load, camera without time, mouse route selection, Enter commitment, survey, salvage, sheltered rest, save/load continuation. |
| Render context | Compatibility / Mesa 25.0.7 / llvmpipe LLVM 19.1.7, 1600×1000, software graphics. |
| Scene diagnostics | 222 draw calls and 317,698 rendered primitives at high water. |
| Software frame sample | 80 frames, median 841.534 ms, p95 973.004 ms. Approximately one frame per second in this software environment; **not a playable-performance claim or target-GPU measurement**. |

CPU timings are from an AMD EPYC 9V74 host. The workload resets every six commands and includes pathfinding, minute ticks and ecology, excluding rendering, imports, sound and file I/O. Do not extrapolate this bounded scene to a large streamed world.

Native screenshots were captured from the actual game viewport, not an external illustration or asset renderer. The low-water frame is minute 0 (16:10, −0.15 m); the high-water frame is minute 127 (18:17, +1.262 m). These are the same scene, evolved by committed actions.

## Art critique and iteration

The first render was rejected as the scene benchmark: excessive pale terrain deposits and a broad sage light/fog wash flattened the material hierarchy. The second revision darkens and separates soil, reduces mineral noise and pale vegetation, gives the refuge localized warmth, and adds a layered background ridge. Close asset review also rejected a toy-like first surveyor; the generator was revised to continuous coat sleeves, a protective hood and anatomically tapered limbs.

The second scene still has inadequate visible terrain relief and graphic-looking planar water. Those are explicit next revisions. The character and grazer remain foundation art. There are no production work animations, foot IK, authored face detail, localized weathering, animated grazer locomotion or target-hardware Forward+ evidence.

| Art dimension | Baseline score (0–4) | Review |
| --- | --- | --- |
| Composition | 2 | Coherent station/mast/cargo relationship; geography needs stronger visible hierarchy. |
| Scale and anatomy | 2 | Measured scale and revised human silhouette; production anatomy/deformation review remains open. |
| Materials | 2 | Original embedded PBR maps; repeated procedural wear and planar water remain visible. |
| Lighting and atmosphere | 2 | Local refuge contrast and ground readability improved; hardware lighting tier unreviewed. |
| Motion and interaction readability | 2 | Real input and minute consequences work; turn presentation needs authored work/locomotion detail. |

**No production art gate is approved.** The foundation is suitable for design iteration; an approved vertical-slice benchmark remains a milestone with acceptance criteria in `ART_BIBLE.md` and `ROADMAP.md`.

## Review fixes after the baseline

- Movement now charges exposure for the deepest water encountered within each minute, preventing dry endpoints from concealing a wet crossing.
- Interrupted movement is being checked against authoritative route progress, so the visual actor cannot traverse steps that never happened.
- Enter commitment is being checked while a landmark button owns keyboard focus.
- Headless/Dummy-audio sessions skip acoustic playback; real output and listening quality remain untested.

These integration refinements require the next rendered smoke run. Reports under `reports/local/` are generated, untracked working evidence; accepted evidence is copied into `reports/` and `docs/media/` at review checkpoints.

## Reproduction and gates still open

Run `python3 tools/validate.py` for content/core/pack checks and `python3 tools/render_smoke.py` on a desktop for actual rendering. A Linux CI machine can supply a normal Xvfb display; the founding sandbox needed an isolated software display with its temporary keymap files relocated to the permitted workspace. No engine source or game rule was modified for that display accommodation.

The benchmark performance target is 60 FPS at 1920×1080 on a named midrange desktop GPU, with budgets described in the architecture/art bible. No such GPU was available for this run. Native Linux/Windows exports, Windows bootstrap, Linux arm64 bootstrap, macOS, listening tests and Forward+ hardware results have not been observed. Remote GitHub Actions status must be recorded only after a run is inspected.
