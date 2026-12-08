# Basin Circuit — captured gallery

**Reviewed 2026-12-08.** These are actual captures of the 1,536 × 1,536 m basin: five districts, 20 destinations and four restorable waystations. All ten PNGs are retained unchanged from the CI artifacts, without resizing, retouching, compositing or generated replacements. Open an image for its original resolution.

Runtime source: [`533267ad5cfba1cccb1c05fd7d35d69f942e6f0b`](https://github.com/dovvnloading/Endless-Survival/commit/533267ad5cfba1cccb1c05fd7d35d69f942e6f0b). The [validation record](BASIN_EXPANSION_VALIDATION.md) explains behavioral coverage and remaining acceptance work; the [artifact manifest](../reports/basin-expansion-ci.json) records provenance and hashes.

## Native Quality reference

Captured on Godot 4.5.1 Standard, Compatibility, X11 and **llvmpipe LLVM 20.1.2**, at **1,600 × 1,000**. The default **Quality** preset uses full 3D resolution, 4× MSAA and a 4,096-pixel shadow atlas. [Native run 48176965559](https://github.com/dovvnloading/Endless-Survival/actions/runs/48176965559) passed [49 atlas-gallery checks](../reports/basin-atlas-render.json) and [63 ordinary expedition input/render checks](../reports/basin-expedition-render.json).

The gallery uses seed 81733 and declared, validated save-position fixtures to inspect distant locations. The Ashbound pair completes an ordinary timed repair inside that fixture. Continuous traversal has its own public-step journey in the validation record; these screenshots establish the observed appearance at their recorded positions.

### The expanded atlas

![Expanded basin atlas with Ashbound Refuge selected and its catalog row visible](media/basin-circuit/atlas-overview.png)

The chart shows the outer circuits, destination catalog and current selection. Ashbound Refuge's highlighted row, map marker and information panel agree; the selected row is fully visible after the first layout.

### Ashbound Refuge — damaged

![Ashbound Refuge with missing roof bays and the Restore waystation action](media/basin-circuit/atlas-refuge-damaged.png)

Open roof bays communicate the refuge's damaged state. The player stands beneath its real structural clearance; the context prompt offers restoration, with one fitting and two reed bundles available in this declared fixture.

### Ashbound Refuge — restored

![Ashbound Refuge after repair, with complete roof, cistern drain and Rest action](media/basin-circuit/atlas-refuge-restored.png)

After the public 1,200-tick repair, 30 world minutes have elapsed. Roof panels and the cistern drain appear, the materials are spent, the commission advances to 1/9, and the context action becomes rest. The same camera makes the change directly comparable.

### Ash Uplands — The Ash Crown

![Five columns of The Ash Crown with the player at the observation site](media/basin-circuit/atlas-ash-crown.png)

Five columns form the district's observation landmark. Outer rocks and trees no longer fall into the repeated diagonal bands found in the first gallery; the formation and its material treatment remain provisional.

### Glasswash — Glasswash Spire

![Braced Glasswash Spire and its footings against a continuous hillside](media/basin-circuit/atlas-glass-spire.png)

The braced mast and footings give this destination a distinct silhouette. The earlier sky opening where detailed terrain met the coarse hillside is closed in this capture. The spire's upper tip is still partly covered by the compass panel.

### Reed Sea — Tidal Observatory

![Tidal Observatory bell frame and gauge with wetland and hillside beyond](media/basin-circuit/atlas-reed-observatory.png)

The bell frame, tide gauge and nearby water establish the observation site. The former terrain-edge sky crack is absent, and the scattered scenery no longer forms parallel bands.

### Basalt Reach — Basalt Archive

![Basalt Archive with Public Water Register sign and stone records](media/basin-circuit/atlas-basalt-archive.png)

The public water register uses piers, a lintel and record tablets to distinguish this destination from the other observation sites. Structure and player meet the visible ground; the distant slopes still need richer ecological and material treatment.

## Actual browser — Performance preset

[Browser run 48176978142](https://github.com/dovvnloading/Endless-Survival/actions/runs/48176978142) captured Chromium **151.0.7922.34**, WebGL 2 through **ANGLE Vulkan SwiftShader**, in a **1,280 × 800** browser viewport. It tested PR merge tree [`354416b108b21107caa492193ea656eccf8854b8`](https://github.com/dovvnloading/Endless-Survival/commit/354416b108b21107caa492193ea656eccf8854b8), containing runtime source `533267ad`.

The [raw browser report](../reports/basin-browser-performance.json) records **30 passing checks in 452.034 seconds**. The harness selected Performance with two ordinary G presses while paused, preserving the entire exported expedition. Movement, pause/map, focus return, long-stall protection, portable imports and a saved mid-drink continuation passed through the actual exported runtime.

The [frame analysis](../reports/basin-browser-frame-analysis.json) measured approximately **2.70 frames per second** over stable Performance intervals, excluding startup, preset transitions and the deliberately induced stall. This is functional software-renderer evidence; that frame delivery is **not smooth gameplay**. Reference-hardware and default-Quality browser acceptance remain open.

### Public graphics control

![Actual browser pause menu with Performance selected](media/basin-circuit/browser-performance.png)

The ordinary pause menu shows Performance selected. This session-only tier renders 3D at 50% scale with MSAA disabled and a 1,024-pixel shadow atlas; interface rendering stays at full resolution. Its rougher scene edges are visible here.

### Browser atlas

![Actual browser basin atlas after ordinary keyboard movement](media/basin-circuit/browser-atlas.png)

The chart is open after keyboard movement near Witness Nine. The report compares complete exported snapshots while it remains open, confirming that reading the atlas pauses progression.

### End of the browser check

![Actual browser final paused state with Performance selected and one water remaining](media/basin-circuit/browser-final.png)

The final frame shows the paused expedition after save/reload and timed-drink continuation. The raw report establishes exact one-time water spending and preservation of the live expedition after an invalid import; those state checks accompany this screenshot.

## Open craft limits

The reviewed frames have no observed missing materials or remaining terrain sky cracks. Distant hills are sparsely dressed, district ecology and material families have limited variety, the Crown forms are elementary, and waystakes are overly bright. Camera framing still puts part of the spire beneath the compass. These remain provisional art and composition issues.

Human play, close-view and motion art review, animation, audio, accessibility and measured reference-GPU performance remain production work. The gallery records the current expansion and its corrected defects; it does not establish AAA production quality.
