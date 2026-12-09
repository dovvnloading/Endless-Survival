# Real-time game and release correction

**Date:** 2026-12-08. This record distinguishes source behavior, actual rendered output, browser interaction and public publication.

## Observed problem

The public Pages site still served the original command game. Its actual launch HTML said “Enter commits” and “Consequential turns”, and its canvas instructions described clicking to plan a route. Meanwhile `main` at `8be373542802bce19de1f69275690bdf5a6fb7b4` contained the real-time 1,536 × 1,536 m expedition. The successful push workflows built and tested it but deliberately skipped deployment. Merging the two earlier PRs therefore did not change the game people could play.

## Changes under review

- Full-window browser play with session controls shown during pause or keyboard focus.
- Compact survival HUD, clickable quick supplies, contextual costs and durations, a side work panel, and responsive reading menus.
- Lower 72° follow camera and a bounded distant landscape sampled from the same geography, plus outer landmark visibility to 1,250 m.
- Walking while drinking or eating; stationary treatment/site work; unchanged tick rate, finite supply costs, hazards and save schema.
- Source revision and dirty-state labels, a validated `build-info.json`, and content-addressed `game-<hash>.pck` files. Runtime remains the same Godot expedition, with the existing five-request browser bridge.

The world remains one authored 2.359296 km² basin with five districts, 20 sites and 24 routes. This pass does not change its geography, saved content identity or collision surface. Original characters, animation, audio and repeated assets still require production work.

## Verification in progress

The pinned Godot 4.5.1 focused core suite passed 213 checks, including moving consumption, sprint suppression, conservation, mid-action save continuation and interruption while entering deep brine. Independent core and world review found no remaining blocker in those changes. Focused world suites passed 4,823 seam/terrain checks, 132 environment checks and 336 atlas checks including 57,396 swept route segments. These counts describe machine invariants, not human play quality.

Full validation, actual combined captures, browser input/persistence and public release confirmation are being completed. A published or visually accepted build is not claimed by this intermediate record.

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
