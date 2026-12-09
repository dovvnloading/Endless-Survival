# Real-time game and release correction

**Date:** 2026-12-08. This record distinguishes source behavior, actual rendered output, browser interaction and public publication.

## Observed problem

The public Pages site still served the original command game. Its actual launch HTML said “Enter commits” and “Consequential turns”, and its canvas instructions described clicking to plan a route. Meanwhile `main` at `8be373542802bce19de1f69275690bdf5a6fb7b4` contained the real-time 1,536 × 1,536 m expedition. The successful push workflows built and tested it but deliberately skipped deployment. Merging the two earlier PRs therefore did not change the game people could play.

## Implemented changes

- Full-window browser play with session controls shown during manual pause or explicit keyboard focus. Reading menus keep their headings clear of browser chrome.
- Compact survival HUD, clickable quick supplies, contextual costs and durations, a side work panel, and responsive reading menus.
- Lower 72° follow camera and a bounded distant landscape sampled from the same geography, plus outer landmark visibility to 1,250 m.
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
| The paused HTML toolbar covered part of the atlas heading. | Publish the read-only pause kind and show automatic browser chrome only for manual pause. Map, journal and guide retain explicit Shift+Tab access to those controls. The browser runner checks that the paused map has no toolbar and remains the map after export. |

The [visual rejection record](../reports/realtime-browser-layout-review.json) retains the observed coordinates and release decision. The resize ordering is explained by Godot 4.5.1's [Window implementation](https://github.com/godotengine/godot/blob/4.5.1-stable/scene/main/window.cpp), which calls `Viewport::_set_size` before attaching its computed screen rectangle, and the [Viewport implementation](https://github.com/godotengine/godot/blob/4.5.1-stable/scene/main/viewport.cpp), which emits `size_changed` from that call. A synchronous callback could nest a second resize and then have its corrected attachment overwritten by the outer call. Deferred delivery removes that reentrancy. The [isolated reproduction](../reports/realtime-resize-probe/README.md) records its fixture and commands; it is not a game-performance or gameplay test.

## Publication status

The revised browser pixel/menu checks and public publication are pending. No public release is claimed until the corrected revision passes, the explicit Pages dispatch deploys it, and the public manifest plus actual game are inspected.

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
