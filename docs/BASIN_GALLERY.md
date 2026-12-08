# Basin Circuit — captured gallery

**Reviewed 2026-12-08.** These are actual captures of the 1,536 × 1,536 m basin: five districts, 20 destinations and four restorable waystations. All sixteen linked PNGs are retained unchanged from the CI artifacts, without resizing, retouching, compositing or generated replacements. Open an image for its original resolution.

Runtime source: [`189da83aa1c997eb733d587a246a4845a3c805b1`](https://github.com/dovvnloading/Endless-Survival/commit/189da83aa1c997eb733d587a246a4845a3c805b1). The [validation record](BASIN_EXPANSION_VALIDATION.md) explains behavioral coverage and remaining acceptance work; the [artifact manifest](../reports/basin-minimum-ci.json) records provenance and hashes. Earlier captures remain in the separate [baseline manifest](../reports/basin-expansion-ci.json).

## Native Quality reference

Captured on Godot 4.5.1 Standard, Compatibility, X11 and **llvmpipe LLVM 20.1.2**, at **1,600 × 1,000**. The default **Quality** preset uses full 3D resolution, 4× MSAA and a 4,096-pixel shadow atlas. [Native run 48185553988](https://github.com/dovvnloading/Endless-Survival/actions/runs/48185553988) passed [49 atlas-gallery checks](../reports/basin-minimum-atlas-render.json) and [63 ordinary expedition input/render checks](../reports/basin-minimum-expedition-render.json). All thirteen normal native frames were reviewed after the shader and camera changes; their recorded poses, time and weather match the earlier baseline. No new rendering defect was observed in those views.

The gallery uses seed 81733 and declared, validated save-position fixtures to inspect distant locations. The Ashbound pair completes an ordinary timed repair inside that fixture. Continuous traversal has its own public-step journey in the validation record; these screenshots establish the observed appearance at their recorded positions.

### The expanded atlas

![Expanded basin atlas with Ashbound Refuge selected and its catalog row visible](media/basin-189da83a/atlas-overview.png)

The chart shows the outer circuits, destination catalog and current selection. Ashbound Refuge's highlighted row, map marker and information panel agree; the selected row is fully visible after the first layout.

### Ashbound Refuge — damaged

![Ashbound Refuge with missing roof bays and the Restore waystation action](media/basin-189da83a/atlas-refuge-damaged.png)

Open roof bays communicate the refuge's damaged state. The player stands beneath its real structural clearance; the context prompt offers restoration, with one fitting and two reed bundles available in this declared fixture.

### Ashbound Refuge — restored

![Ashbound Refuge after repair, with complete roof, cistern drain and Rest action](media/basin-189da83a/atlas-refuge-restored.png)

After the public 1,200-tick repair, 30 world minutes have elapsed. Roof panels and the cistern drain appear, the materials are spent, the commission advances to 1/9, and the context action becomes rest. The same camera makes the change directly comparable.

### Ash Uplands — The Ash Crown

![Five columns of The Ash Crown with the player at the observation site](media/basin-189da83a/atlas-ash-crown.png)

Five columns form the district's observation landmark. Outer rocks and trees no longer fall into the repeated diagonal bands found in the first gallery; the formation and its material treatment remain provisional.

### Glasswash — Glasswash Spire

![Braced Glasswash Spire and its footings against a continuous hillside](media/basin-189da83a/atlas-glass-spire.png)

The braced mast and footings give this destination a distinct silhouette. The earlier sky opening where detailed terrain met the coarse hillside is closed in this capture. The spire's upper tip is still partly covered by the compass panel.

### Reed Sea — Tidal Observatory

![Tidal Observatory bell frame and gauge with wetland and hillside beyond](media/basin-189da83a/atlas-reed-observatory.png)

The bell frame, tide gauge and nearby water establish the observation site. The former terrain-edge sky crack is absent, and the scattered scenery no longer forms parallel bands.

### Basalt Reach — Basalt Archive

![Basalt Archive with Public Water Register sign and stone records](media/basin-189da83a/atlas-basalt-archive.png)

The public water register uses piers, a lintel and record tablets to distinguish this destination from the other observation sites. Structure and player meet the visible ground; the distant slopes still need richer ecological and material treatment.

## Lighting and return views

The ordinary native scenario also retains six views of the original refuge, weather, route arrival and map. These are actual Quality captures from the same updated source. The scenario uses accelerated fixed-step sequences; its timing does not establish ordinary real-time delivery or hardware performance.

| Capture | Reviewed content |
| --- | --- |
| [Opening](media/basin-189da83a/expedition-opening.png) | Reference daylight, refuge materials, terrain and player contact. |
| [Dusk](media/basin-189da83a/expedition-dusk.png) | Changing sky and low-angle light. |
| [Night](media/basin-189da83a/expedition-night.png) | Refuge lantern, dark terrain and readable local surroundings. |
| [Rain](media/basin-189da83a/expedition-rain.png) | Wet surfaces, rain and atmosphere. |
| [Ridge](media/basin-189da83a/expedition-ridge.png) | Overlook composition and resolved camera clearance. |
| [Map](media/basin-189da83a/expedition-map.png) | Ordinary scenario atlas and paused UI. |

## Actual browser — Minimum preset

[Browser run 48185562474](https://github.com/dovvnloading/Endless-Survival/actions/runs/48185562474) captured Chromium **151.0.7922.34**, WebGL 2 through **ANGLE Vulkan SwiftShader**, in a **1,280 × 800** browser viewport. It tested clean PR merge tree [`b6fc3c34d48057e17688614043e250ce69aa46f9`](https://github.com/dovvnloading/Endless-Survival/commit/b6fc3c34d48057e17688614043e250ce69aa46f9), containing runtime source `189da83a`.

The [raw browser report](../reports/basin-browser-minimum.json) records **32 passing checks in 396.073 seconds**. The harness selected Minimum with three ordinary G presses while paused, preserving the entire exported expedition on both launch and reload. Movement, pause/map, focus return, long-stall protection, portable imports and a saved mid-drink continuation passed through the actual exported runtime.

The [frame analysis](../reports/basin-browser-minimum-frame-analysis.json) measured approximately **3.67 frames per second** over named post-selection intervals, excluding startup, preset transitions and the deliberately induced stall. Their maximum gap was **350 ms**; the induced stall remains separately recorded and correctly paused the game. This is functional software-renderer evidence; that frame delivery is **not smooth gameplay**. Different presets and runners prevent attributing a measured speedup to the shader changes. Reference-hardware and default-Quality browser acceptance remain open.

### Public graphics control

![Actual browser pause menu with Minimum selected](media/basin-189da83a/browser-minimum.png)

The ordinary pause menu shows Minimum selected. This session-only tier renders 3D at 25% width/height with MSAA disabled and a 512-pixel shadow atlas; interface rendering stays at full resolution. Its intentionally coarse scene edges are visible here. Quality, Balanced and Performance retain their existing settings.

### Browser atlas

![Actual browser basin atlas after ordinary keyboard movement](media/basin-189da83a/browser-atlas.png)

The chart is open after keyboard movement near Witness Nine. The report compares complete exported snapshots while it remains open, confirming that reading the atlas pauses progression.

### End of the browser check

![Actual browser final paused state with Minimum selected and one water remaining](media/basin-189da83a/browser-final.png)

The final frame shows the paused expedition after save/reload and timed-drink continuation. The raw report establishes exact one-time water spending and preservation of the live expedition after an invalid import; those state checks accompany this screenshot.

## Open craft limits

The reviewed frames have no observed missing materials or remaining terrain sky cracks. Distant hills are sparsely dressed, district ecology and material families have limited variety, the Crown forms are elementary, and waystakes are overly bright. Camera framing still puts part of the spire beneath the compass. These remain provisional art and composition issues.

Human play, close-view and motion art review, animation, audio, accessibility and measured reference-GPU performance remain production work. The gallery records the current expansion and its corrected defects; it does not establish AAA production quality.
