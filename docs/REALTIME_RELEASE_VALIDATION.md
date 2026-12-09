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

## Retained publication failures (PR #4)

The first attempt of the explicit [publication workflow](https://github.com/dovvnloading/Endless-Survival/actions/runs/48214281058/attempts/1) failed its browser gate after 27 successful checks, and deployment was skipped. The [raw failure report](../reports/realtime-publication-failure.json), [provenance](../reports/realtime-publication-failure-provenance.json) and [actual failure capture](media/realtime-browser/publication-failure.png) are retained. Its clean source and game pack were byte-identical to the accepted candidate above.

The map-close key reached the game: the captured pause kind changed from `map` to `pause`, and the image explicitly reads “Paused after a long frame.” The canvas remained focused and the document visible, with no page/runtime errors. Minimum / SwiftShader frame delivery on this runner straddled the existing 500 ms stall boundary. This is sustained software-rendering pressure, not a lost key or a source mismatch. The captured telemetry has a 360-window cap and does not cover the entire final timeout. The earlier successful run does not establish adequate rendering headroom on every software host.

Bounded [native diagnostics](../reports/realtime-render-diagnostics/README.md) did not establish a worthwhile production change. At the same opening, unchanged camera following took 1.402 ms p50 and complete projection 1.644 ms p50 in the native headless engine. A separate native llvmpipe 512 → 256 → 512 shadow-atlas comparison measured means of 105.18 → 116.18 → 127.68 ms; the drift between unchanged controls dominated any demonstrated benefit. The simulation snapshot, camera, lights, geometry and interface remained fixed. These diagnostics do not measure browser/WASM or SwiftShader cost. No speculative cache, rendering-quality reduction or safeguard change followed them.

The single unchanged [repeat](https://github.com/dovvnloading/Endless-Survival/actions/runs/48214281058/attempts/2) also failed, after 20 successful checks: the game briefly resumed, then its real long-frame pause made the session toolbar visible during the active-play assertion. Its [raw report](../reports/realtime-publication-attempt2-failure.json), [provenance](../reports/realtime-publication-attempt2-failure-provenance.json) and [actual image](media/realtime-browser/publication-attempt2-failure.png) are preserved separately. It used the same clean source and byte-identical game pack. Evidence upload succeeded without deleting the first artifact; deployment was skipped again.

No further unchanged retry was used as a release remedy. The two failures required more rendering headroom in the explicit Minimum tier. The correction, its new acceptance and the separately observed public release are recorded below; these failed attempts remain evidence for their original runtime and settings.

## Minimum rendering correction

A separate native [shadow-pass diagnostic](../reports/realtime-shadow-pass-diagnostic/README.md) kept the opening, camera, complete saved state, 512 atlas, other light parameters, geometry and interface fixed, then measured sun shadows on → off → on. Mean awaited frames were 115.30 → 76.91 → 96.73 ms. The disabled pass had 20.5–33.3% lower mean awaited-frame time than the two enabled controls; draw calls fell from 212 to 113 and rendered primitives from 441,051 to 227,539. All three images were inspected. The shadow-free view is visibly flatter and loses dynamic contact shadows, so this is an explicit visual tradeoff. These native llvmpipe measurements identify a candidate reduction; they do not establish a SwiftShader gain.

The revised public **Minimum — sun shadows off** preset disables that directional shadow pass. It retains 25% 3D width/height, full-resolution interface text, the same geometry, sunlight, materials and configured shadow parameters. Quality remains the fresh-session default; Quality, Balanced and Performance retain sun shadows, and returning to any of them restores the light's actual shadow setting. The ordinary G/menu controls select the tier. The existing read-only browser status now also reports the actual light setting so browser checks can verify its effect through public controls.

Simulation, saves, input clearing, explicit resume, focus handling and the 500 ms stall guard are unchanged. Focused integration passed 138 checks, including real G/GUI selection, invalid selections, exact Quality restoration and byte-identical unfinished saves. The exported-browser runner retains its previous 47 checks and adds eight actual-shadow observations across ordinary selection and reload. The complete 55-check result for this corrected candidate is recorded below.

A focused native public-control review passed 12 checks. Four ordinary G presses opened the pause menu and selected Balanced → Performance → Minimum. The [actual image](media/realtime-minimum-public.png) was inspected: the shadow-off label and complete explanation are readable and contained in the panel. The [raw review](../reports/realtime-minimum-public.json) and [provenance](../reports/realtime-minimum-public-provenance.json) record the unchanged complete opening state and before/after runtime fingerprint `7cb74f8b3ed95108b539c5390b8bcdf617c108c0988f25fa97cf29dbefae9528`. This was a modified working-tree capture, explicitly recorded as such; it is not represented as a clean-commit capture.

The full pinned-engine validator also passed on these inputs, including all simulation and traversal suites, the complete journey, environment, 138 integration checks, historical first-week save continuation, resource-pack export and isolated packed startup. Its [bounded machine report](../reports/realtime-minimum-validation.json) and [input provenance](../reports/realtime-minimum-validation-provenance.json) preserve that result. Machine validation, native review, browser acceptance and public delivery remain separate evidence; the observed results follow.

## Minimum browser acceptance (PR #5)

The corrected [PR #5 Chromium run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48220057151) passed **55 of 55 checks** in **671.775 seconds** on clean merge revision `4b8818037d8fcfd162b024a3c68a06eb96215ff4`. It used Chromium 151.0.7922.34 / SwiftShader, a 1280 × 800 viewport and public **Minimum — sun shadows off**. Initial startup and a fresh reload both began in Quality with the actual sun-shadow flag enabled; ordinary G selection reached Minimum with the flag disabled. Full-state pause/map/focus/stall boundaries, movement, portable import/export, durable midtask storage/reload and rejected-import preservation passed. The elapsed duration is the automation run's length, not a game frame-time statistic.

The [unchanged raw report](../reports/realtime-minimum-browser.json), [build manifest](../reports/realtime-minimum-browser-build.json) and [artifact/image provenance](../reports/realtime-minimum-browser-provenance.json) bind the pass to runtime-source SHA256 `7cb74f8b3ed95108b539c5390b8bcdf617c108c0988f25fa97cf29dbefae9528`. The accepted PR artifact contains `game-e8667c5a0f1a.pck`, **19,510,316 bytes**, SHA256 `e8667c5a0f1a49db3d078df3ce6bccdf84c174f38534793cc926fdd1a665b89e`. This PR run did not deploy. The publication workflow's own artifact and actual public response are checked separately below.

All four preserved browser frames were directly inspected:

| Corrected Minimum frame | Observed result |
| --- | --- |
| [1024 × 720](media/realtime-minimum-browser/01-resized-1024x720.png) | The rendered world reaches both sides after shrinking the viewport. |
| [1280 × 800](media/realtime-minimum-browser/01-resized-1280x800.png) | Both edges remain filled after returning to the larger viewport; the sun-shadow-off label and explanation are readable. |
| [Active exploration](media/realtime-minimum-browser/02-active-exploration.png) | The compact HUD remains visible with no HTML session toolbar or footer covering play. |
| [Atlas](media/realtime-minimum-browser/04-map.png) | The heading and controls remain unobstructed; existing legend/north glyph fallback boxes persist. |

The provenance's bounded frame summary includes whole sampling windows inside confirmed Minimum intervals and excludes only windows overlapping the deliberately induced stall. Across **193 windows / 770 observed frames**, the **median of window-p50 gaps was 283.3 ms**; it is not an aggregate-frame percentile. Two gaps exceeded 500 ms, with a maximum of 550 ms, in windows ending with the published paused state. Within the first 30 seconds after map close, the retained complete windows contain 100 frames, a maximum gap of 300.1 ms and no gap above 500 ms. The deliberate 750 ms stall still paused the game and kept its state stable. These are functional software-renderer observations on the reported AMD EPYC 9V74 host, not smooth-play or target-GPU acceptance. Both earlier publication failures remain valid evidence.

## Native Quality review of the Minimum correction

The [native source run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48220024974) passed on exact candidate `9231feb386c374a5921499553339e9c3d3bfd0bd`, including the full machine gate, **63 expedition render checks** and **49 atlas-gallery checks**. Its [foundation artifact](https://github.com/dovvnloading/Endless-Survival/actions/runs/48220024974/artifacts/16246880100) was verified at **29,864,446 bytes**, SHA256 `d24cf43f0e3db8cd2f59b0d24189f1c4cb0f2e05aa4884c28b111ff93991b64e`. The unchanged [expedition report](../reports/realtime-minimum-native/expedition-render.json), [atlas report](../reports/realtime-minimum-native/atlas-gallery.json) and [provenance](../reports/realtime-minimum-native/provenance.json) retain the source, counters, archive identity and reviewed image hashes. The subsequent [main-branch foundation/native run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48222557363) also succeeded on exact merged revision `4b8818037d8fcfd162b024a3c68a06eb96215ff4`; that workflow completion is separate from the inspected images preserved here from candidate `9231feb`.

All **13 normal images** were directly reviewed: six expedition views and seven atlas views. Default Quality remained at scale 1.0, 4× MSAA, a 4,096-pixel atlas, full shadow depth and actual `sun_shadows_enabled=true`; the recorded restoration also re-enabled shadows. Godot 4.5.1 ran Compatibility on X11 / llvmpipe LLVM 20.1.2 at 1600 × 1000. No new blocking layout or rendering defect was found in those views. Broad dark terrain bands and the steep camera angle at the obstructed ridge arrival remain visible limitations; their cause or broader severity is not inferred from this narrow review. Atlas outer-site captures remain declared position fixtures, and diagnostics remain separate from the normal gallery.

The expedition harness reported awaited-frame p50/p95 **2,126.406 / 5,400.350 ms** on that native software renderer. Those timings are not compared as a speedup against another host or the earlier local run. This is Quality appearance/regression evidence, not browser, smooth-play or target-hardware performance acceptance.

## Live public verification

The explicit [publication run 48222609816](https://github.com/dovvnloading/Endless-Survival/actions/runs/48222609816) deployed accepted revision `4b8818037d8fcfd162b024a3c68a06eb96215ff4`. Its [final browser report](../reports/realtime-publication-final.json), [build manifest](../reports/realtime-publication-final-build.json) and [provenance](../reports/realtime-publication-final-provenance.json) record **55 of 55 checks passed in 632.331 seconds** before deployment. That separate SwiftShader run used the public Minimum preset and an Intel Xeon Platinum 8573C host. Its manifest and game payload were byte-identical to the accepted PR #5 artifact. This workflow result establishes the exported-browser gate and deployment; it does not replace interaction with the actual public URL.

### Public HTTP identity

At **2026-12-09 03:56:03 UTC**, fresh reads of the public `build-info.json`, `index.html` and game pack returned **HTTP 200** with the accepted bytes. The [live HTTP/release evidence](../reports/realtime-live-release.json) preserves the responses, hashes and manifest comparison:

| Public identity | Actual observation |
| --- | --- |
| Source revision | `4b8818037d8fcfd162b024a3c68a06eb96215ff4`, clean |
| Runtime mode | `exploration` |
| Runtime-source SHA256 | `7cb74f8b3ed95108b539c5390b8bcdf617c108c0988f25fa97cf29dbefae9528` |
| Public resource pack | `game-e8667c5a0f1a.pck`, 19,510,316 bytes |
| Pack SHA256 | `e8667c5a0f1a49db3d078df3ce6bccdf84c174f38534793cc926fdd1a665b89e` |
| Shell and manifest | Exact accepted responses; the shell selects the content-addressed real-time pack. |

### Connected local-browser limitation

The [connected-browser record](../reports/realtime-live-browser-local.json) confirms that the public launch page and loaded canvas identified the clean released revision. The game loaded, and ordinary G selection showed sun shadows enabled for Quality/Balanced/Performance and disabled for Minimum. However, Quality at **1920 × 855**, Minimum at **1920 × 855**, and Minimum at **1280 × 800** repeatedly returned to **“Paused after a long frame.”** The canvas remained focused and the document visible; the observed position and time did not advance, and no runtime errors were reported. No persistence action was invoked. Rendering cost and observation/tool overhead were not isolated. This attempt did **not** establish successful live movement or reliable playability in that environment.

### Cloud-browser limitation

The separate [cloud-browser attempt](../reports/realtime-live-browser-cloud.json) could not start the game because WebGL2 was unavailable. It establishes a capability limit of that environment, not a gameplay pass. Neither this limitation nor the connected-browser long-frame pauses are erased by CI results.

### Public-URL CI attempts

The first [public-URL check, run 48228482450](https://github.com/dovvnloading/Endless-Survival/actions/runs/48228482450), stopped after **seven identity/setup checks in 8.452 seconds**, before gameplay. Chromium had evicted the pack response from its inspector cache before the QA collector could read and hash that body. The separate HTTP pack download matched the accepted manifest, but the actual browser-response hash gate did not complete. Its [raw failure report](../reports/realtime-live-browser-attempt1-failure.json), [public manifest](../reports/realtime-live-browser-attempt1-build.json) and [provenance](../reports/realtime-live-browser-attempt1-provenance.json) preserve those distinct results. The [failure image](media/realtime-live-browser-attempt1/failure.png) shows the launch loading screen at 33%, not active gameplay. This collector failure establishes neither successful nor failed live movement.

The narrow QA correction uses one CDP session with a 64 MiB total response buffer and 32 MiB per-resource buffer, reads the retained body through that same session, and preserves the exact browser-response byte count and SHA256 checks. It detaches the collector before gameplay. The corrected checker revision is `990a96aec715fa83eeb9b1992ad0556ed3e198ab`; it remains separate from published runtime revision `4b8818037d8fcfd162b024a3c68a06eb96215ff4`. Runtime inputs and the 500 ms safeguard are unchanged.

A separate bounded [public-URL smoke run 48229582851](https://github.com/dovvnloading/Endless-Survival/actions/runs/48229582851) recorded **29 of 29 checks passed in 126.891 seconds**. This checker loads the actual published Pages URL and exercises ordinary controls while keeping runtime source and the 500 ms safeguard unchanged. Its [raw public-browser record](../reports/realtime-live-browser.json), [observed manifest](../reports/realtime-live-browser-build.json) and [artifact/image provenance](../reports/realtime-live-browser-provenance.json) retain the actual observations. The browser received one completed, unredirected pack response: its 19,510,316 bytes and SHA256 `e8667c5a0f1a49db3d078df3ce6bccdf84c174f38534793cc926fdd1a665b89e` matched the accepted public pack. This smoke is distinct from both the local connected-browser attempt and the 55-check local-export gate; it did not rebuild or deploy the game.

| Public-URL CI observation | Recorded result |
| --- | --- |
| Observation time | Run began 2026-12-09 04:36:18.598585 UTC; recorded elapsed duration 126.891 seconds. |
| Renderer and viewport | Chromium 151.0.7922.34 / ANGLE SwiftShader WebGL2, 1280 × 800, device-pixel ratio 1. |
| Observed graphics preset | Fresh-session Quality, then ordinary paused G selection through Balanced and Performance to Minimum for movement and map checks. |
| Actual sun-shadow setting | `sun_shadows_enabled=false` |
| Direct interaction and lifecycle | Held S moved from (−4000, 6000) to (−2320, 8336) mm while minute 0 advanced to 1. The open map held minute 2 and (−2005, 8774) mm. After map close, held W returned to (−4000, 6000) mm while minute 3 advanced to 4. The session finished manually paused, with no JavaScript or Godot runtime errors. |
| Actual active/map captures | [Active play](media/realtime-live-browser/active.png) and [map](media/realtime-live-browser/map.png) were each directly reviewed by the gameplay and root reviewers. The world fills the viewport without black side gutters or HTML chrome; the fitted map has an unobstructed heading, controls, destination list and world-paused label. |
| Remaining session limitations | Minimum is visibly coarse. Broad dark terrain bands and existing north/legend glyph placeholder boxes remain. This short software-rendered session does not establish sustained frame delivery or target-device performance. |

The accepted PR artifact, publication artifact and public response retain separate identities and checks. The public pack was verified against its manifest; a launch caption alone would not prove delivery. Public-URL CI establishes only its recorded interactions and environment; it does not repeat the 55-check gate’s persistence, import, focus, induced-stall and resize coverage. The connected local-browser limitation and cloud capability failure remain open observations, and none of these records certifies all-platform playability, smooth Quality rendering, human journey quality or target-hardware performance.

## Observed limits

The earlier local native images used Godot 4.5.1 Compatibility at 1600 × 1000, default Quality, on llvmpipe. That expedition harness measured awaited-frame p50/p95 of roughly 1,302/3,551 ms on its software renderer. It used accelerated public fixed steps, not automatic real-time frame delivery. The atlas's outer-site images use declared position fixtures. These establish appearance and state, not a complete player journey, human play quality or smooth target-GPU performance. Chromium's Minimum fallback is also a software-rendered functional check.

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
