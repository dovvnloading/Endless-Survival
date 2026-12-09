# Real-time game and release correction

**Date:** 2026-12-08. This record distinguishes source behavior, actual rendered output, browser interaction and public publication.

## Observed problem

The public Pages site still served the original command game. Its actual launch HTML said “Enter commits” and “Consequential turns”, and its canvas instructions described clicking to plan a route. Meanwhile `main` at `8be373542802bce19de1f69275690bdf5a6fb7b4` contained the real-time 1,536 × 1,536 m expedition. The successful push workflows built and tested it but deliberately skipped deployment. Merging the two earlier PRs therefore did not change the game people could play.

## Implemented changes

- Full-window browser play with session controls shown with the standard pause menu or explicit keyboard focus. Focus-loss and long-frame safeguards use that same pause menu; reading menus keep their headings clear of browser chrome.
- Compact survival HUD, clickable quick supplies, contextual costs and durations, a side work panel, and responsive reading menus.
- Lower follow camera with a 72° field of view and a bounded distant landscape sampled from the same geography, plus outer landmark visibility to 1,250 m.
- Walking while drinking or eating; stationary treatment/site work; unchanged tick rate, finite supply costs, hazards and save schema.
- Source revision and dirty-state labels, a validated `build-info.json`, and content-addressed `game-<hash>.pck` files. Runtime remains the same Godot expedition, with the existing five-request browser bridge.

The world remains one authored 2.359296 km² basin with five districts, 20 sites and 24 routes. This pass does not change its geography, saved content identity or collision surface. Original characters, animation, audio and repeated assets still require production work.

## Verification and visual rejection of the first browser candidate

The pinned Godot 4.5.1 full local validator passed, including core, clock, fieldwork, atlas traversal, terrain, environment, application integration, retained historical policies and isolated packed startup. The core suite passed 213 checks, including moving consumption, sprint suppression, conservation, mid-action save continuation and interruption while entering deep brine. Focused world suites passed 4,823 seam/terrain checks, 132 environment checks and 336 atlas checks including 57,396 swept route segments. The final focused integration after the resize correction passed 138 checks. Twelve release-identity regressions passed. These counts describe machine invariants, not human play quality.

The [native CI run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48207616215) passed on candidate `9b2adf8c2e5ea20430c6672ef677cac23bf1c788`; the [PR foundation run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48207674783) also passed. Local rendered journey and atlas checks passed 63 and 49 checks respectively. Review inspected six ordinary expedition frames, two explicit diagnostics and seven atlas frames. The first expedition capture began before a wrapped objective-label height correction; it must not be used as final HUD evidence. A separate clean-candidate capture then passed 15 checks and directly verified the corrected [opening](media/realtime-opening.png) and [work panel](media/realtime-work.png). Its [report](../reports/realtime-hud.json) and [before/after provenance](../reports/realtime-hud-provenance.json) bind both images to clean `9b2adf8c` and runtime-source fingerprint `3a8fe93e047af1cc05b9fe507d46ccef27ee15c71cef67a9ad0e7ed1d6b25e56`.

The [first exported Chromium run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48207674805) passed all **42 automated checks** on the exact merge revision `683ea8713f5dfabf6839518bb4ee6be8cba15c7d`. The [unchanged raw report](../reports/realtime-browser-first-pass.json) records Minimum graphics on SwiftShader, continuous keyboard movement, pause/map/focus/stall boundaries, complete portable imports, durable mid-task storage and reload, exact work continuation, rejected imports and no runtime errors. The manifest matched that clean revision and selected `game-2b9a3a3cf47e.pck` (19,510,028 bytes; SHA256 `2b9a3a3cf47e02099880c4adcef7c897ba8c18a2e301077b9050569e98d71d64`).

**That candidate was merged but was not published.** Its actual screenshots exposed two defects that its original DOM-only surface checks missed:

| Observed defect | Correction and stronger evidence |
| --- | --- |
| Returning from 1024 × 720 to 1280 × 800 left roughly 72 px black gutters even though the canvas dimensions were correct. Reloading removed them. | Defer the Godot scaling listener until the outer window resize finishes attaching its surface. A small native framebuffer fixture reproduces black edge pixels with the old listener and filled edge pixels with the deferred listener. The browser runner now inspects six actual captured-PNG edge pixels after each resize. |
| The paused HTML toolbar covered part of the atlas heading. | Publish the read-only pause kind and show automatic browser chrome with the standard pause menu. Map, journal and guide retain explicit Shift+Tab access to those controls. The browser runner checks that the paused map has no toolbar and remains the map after export. |

The [visual rejection record](../reports/realtime-browser-layout-review.json) retains the observed coordinates and release decision. The resize ordering is explained by Godot 4.5.1's [Window implementation](https://github.com/godotengine/godot/blob/4.5.1-stable/scene/main/window.cpp), which calls `Viewport::_set_size` before attaching its computed screen rectangle, and the [Viewport implementation](https://github.com/godotengine/godot/blob/4.5.1-stable/scene/main/viewport.cpp), which emits `size_changed` from that call. A synchronous callback could nest a second resize and then have its corrected attachment overwritten by the outer call. Deferred delivery removes that reentrancy. The [isolated reproduction](../reports/realtime-resize-probe/README.md) records its fixture and commands; it is not a game-performance or gameplay test.

## Viewport-correction candidate (PR #4)

The corrected [Chromium run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48210821195) passed **47 of 47 checks** on clean merge revision `d3868e40d196b9c3b9c3194a2162174d447484ad`. Its [foundation run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48210821181) and the [native main-branch run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48213999313) also passed on that same revision. The browser session took 921.701 seconds on Chromium 151 / SwiftShader in Minimum graphics. That timing is a test duration, not a game frame-rate measurement.

The [unchanged raw browser report](../reports/realtime-browser-accepted.json), [build manifest](../reports/realtime-browser-accepted-build.json) and [artifact/image provenance](../reports/realtime-browser-accepted-provenance.json) preserve the accepted result. Its runtime-source SHA256 is `7381e55e886801266fa35ef4e8e892df93bf42d5e06f605606e20768f32342e2`; the accepted PR artifact selects `game-00ca1b1b6fbb.pck`, 19,510,108 bytes, SHA256 `00ca1b1b6fbb93e27e30ef7b97e8954614e360ffd2170e3c28f238e9febefead`. The publication workflow builds its own artifact, whose identity is checked separately below.

Review inspected all four captures directly, including the actual edge pixels after both resizes:

| Accepted browser frame | Observed result |
| --- | --- |
| [1024 × 720](media/realtime-browser/01-resized-1024x720.png) | The game fills the rendered width after shrinking the viewport. |
| [1280 × 800](media/realtime-browser/01-resized-1280x800.png) | The game fills both edges after returning to the larger viewport; the former black gutters are absent. |
| [Atlas](media/realtime-browser/04-map.png) | The heading is unobstructed by browser chrome. The separate interaction check preserves this map through portable export. |
| [Active exploration](media/realtime-browser/02-active-exploration.png) | Held-key movement precedes the capture; the compact game HUD is visible without the HTML session toolbar. |

Small map-symbol font fallback boxes remain beside readable legend labels and the north indicator. They are a cosmetic limitation, not accepted evidence of finished typography.

## Publication status

The first attempt of the explicit [publication workflow](https://github.com/dovvnloading/Endless-Survival/actions/runs/48214281058/attempts/1) failed its browser gate after 27 successful checks, and deployment was skipped. The [raw failure report](../reports/realtime-publication-failure.json), [provenance](../reports/realtime-publication-failure-provenance.json) and [actual failure capture](media/realtime-browser/publication-failure.png) are retained. Its clean source and game pack were byte-identical to the accepted candidate above.

The map-close key reached the game: the captured pause kind changed from `map` to `pause`, and the image explicitly reads “Paused after a long frame.” The canvas remained focused and the document visible, with no page/runtime errors. Minimum / SwiftShader frame delivery on this runner straddled the existing 500 ms stall boundary. This is sustained software-rendering pressure, not a lost key or a source mismatch. The captured telemetry has a 360-window cap and does not cover the entire final timeout. The earlier successful run does not establish adequate rendering headroom on every software host.

Bounded [native diagnostics](../reports/realtime-render-diagnostics/README.md) did not establish a worthwhile production change. At the same opening, unchanged camera following took 1.402 ms p50 and complete projection 1.644 ms p50 in the native headless engine. A separate native llvmpipe 512 → 256 → 512 shadow-atlas comparison measured means of 105.18 → 116.18 → 127.68 ms; the drift between unchanged controls dominated any demonstrated benefit. The simulation snapshot, camera, lights, geometry and interface remained fixed. These diagnostics do not measure browser/WASM or SwiftShader cost. No speculative cache, rendering-quality reduction or safeguard change followed them.

The single unchanged [repeat](https://github.com/dovvnloading/Endless-Survival/actions/runs/48214281058/attempts/2) also failed, after 20 successful checks: the game briefly resumed, then its real long-frame pause made the session toolbar visible during the active-play assertion. Its [raw report](../reports/realtime-publication-attempt2-failure.json), [provenance](../reports/realtime-publication-attempt2-failure-provenance.json) and [actual image](media/realtime-browser/publication-attempt2-failure.png) are preserved separately. It used the same clean source and byte-identical game pack. Evidence upload succeeded without deleting the first artifact; deployment was skipped again.

No further unchanged retry is being used as a release remedy. The two failures require more rendering headroom in the explicit Minimum tier. No public release is claimed until a corrected candidate passes, deploys and is inspected on the public site.

## Minimum rendering correction

A separate native [shadow-pass diagnostic](../reports/realtime-shadow-pass-diagnostic/README.md) kept the opening, camera, complete saved state, 512 atlas, other light parameters, geometry and interface fixed, then measured sun shadows on → off → on. Mean awaited frames were 115.30 → 76.91 → 96.73 ms. The disabled pass was 20.5–33.3% faster than both enabled controls; draw calls fell from 212 to 113 and rendered primitives from 441,051 to 227,539. All three images were inspected. The shadow-free view is visibly flatter and loses dynamic contact shadows, so this is an explicit visual tradeoff. These native llvmpipe measurements identify a candidate reduction; they do not establish a SwiftShader gain.

The revised public **Minimum — sun shadows off** preset disables that directional shadow pass. It retains 25% 3D width/height, full-resolution interface text, the same geometry, sunlight, materials and configured shadow parameters. Quality remains the fresh-session default; Quality, Balanced and Performance retain sun shadows, and returning to any of them restores the light's actual shadow setting. The ordinary G/menu controls select the tier. The existing read-only browser status now also reports the actual light setting so browser checks can verify its effect through public controls.

Simulation, saves, input clearing, explicit resume, focus handling and the 500 ms stall guard are unchanged. Focused integration passed 138 checks, including real G/GUI selection, invalid selections, exact Quality restoration and byte-identical unfinished saves. The exported-browser runner retains its previous 47 checks and adds eight actual-shadow observations across ordinary selection and reload; those 55 checks still require a complete observed browser run.

A focused native public-control review passed 12 checks. Four ordinary G presses opened the pause menu and selected Balanced → Performance → Minimum. The [actual image](media/realtime-minimum-public.png) was inspected: the shadow-off label and complete explanation are readable and contained in the panel. The [raw review](../reports/realtime-minimum-public.json) and [provenance](../reports/realtime-minimum-public-provenance.json) record the unchanged complete opening state and before/after runtime fingerprint `7cb74f8b3ed95108b539c5390b8bcdf617c108c0988f25fa97cf29dbefae9528`. This was a modified working-tree capture, explicitly recorded as such; it is not represented as a clean-commit capture.

The full pinned-engine validator also passed on these inputs, including all simulation and traversal suites, the complete journey, environment, 138 integration checks, historical first-week save continuation, resource-pack export and isolated packed startup. Its [bounded machine report](../reports/realtime-minimum-validation.json) and [input provenance](../reports/realtime-minimum-validation-provenance.json) preserve that result. Clean browser acceptance and public publication of this corrected candidate are pending.

## Observed limits

Native images used Godot 4.5.1 Compatibility at 1600 × 1000, default Quality, on llvmpipe. The expedition harness measured awaited-frame p50/p95 of roughly 1,302/3,551 ms on that software renderer. It used accelerated public fixed steps, not automatic real-time frame delivery. The atlas's outer-site images use declared position fixtures. These establish appearance and state, not a complete player journey, human play quality or smooth target-GPU performance. Chromium's Minimum fallback is also a software-rendered functional check.

The ridge-arrival diagnostic remains a camera usability limit: nearby cairns force a steep overhead angle. Its unobstructed overlook image follows 36 public walking steps back along the route. The local shadow-disabled image is an explicit diagnostic. Repeated scenery, provisional character animation, route stakes and simple water highlights remain visible production work; none is promoted to final art by this release correction.

## Reproduce

```bash
python3 tools/bootstrap.py
python3 tools/validate.py
python3 tools/test_web_build_identity.py
python3 tools/render_expedition.py
python3 tools/render_atlas.py
python3 tools/export_web.py
python3 tools/test_expedition_browser.py --quality minimum
```

Native capture needs a graphical display; CI uses Xvfb. Browser acceptance needs Chromium and Playwright. Minimum on a software renderer is a functional check, not proof of smooth Quality play or target-GPU performance. Preserve the 500 ms stall pause, explicit resume, focus safeguards and no offline catch-up.
