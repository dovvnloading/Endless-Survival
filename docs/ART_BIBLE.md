# Endless Survival — Art Bible

**Setting:** The Sounding · **Current benchmark:** the real-time Rill Basin expedition, anchored at Witness Nine.
**Status:** current exploration art direction and measurable acceptance gates, updated 2026-12-08. See the [production plan and region plot](OPEN_WORLD_PRODUCTION_PLAN.md). Historical M0/M1 captures remain evidence of their own compositions.
**Important distinction:** procedural foundation assets are original development assets. They do not become production quality merely because they render correctly. The first build must report its observed quality and failed gates.

## 1. Visual thesis

A cold inhabited landscape, mineral water and weathered working structures, seen through a controllable perspective exploration camera. Warmth is scarce and local. Every built object should suggest its weight, maker, use and exposure history.

The direction is sophisticated, physically grounded and voxel-inspired. Broad forms may retain deliberate planar construction and stepped geological strata. Silhouettes, scale, materials and lighting must remain convincing. Minecraft-like cubic landscapes, toy anatomy, cartoon saturation and interchangeable low-poly asset packs do not serve this project.

Voxel construction is a production technique, not the visual subject. The viewer should read **a wet basalt shelf, a heavy iron brace and a human taking shelter** before noticing how those shapes were built.

## 2. Witness Nine composition

The scene uses three connected visual groups:

1. **The refuge:** a low gauge-house on the west/north upland, with a warm protected opening, practical supports and restrained evidence of habitation.
2. **The witness:** a narrow sounding mast, tension stays, a readable gauge and worn work area between shelter and channel.
3. **The exposed country:** uneven brine margins, stranded cargo, pale reeds and broken rock shelves to the east.

At the default camera, the player should locate refuge, crossing, mast and exposed work without interface arrows covering the environment. Use silhouette, light, path wear and negative space. Do not make every prop a bright interaction beacon.

The default expedition uses a perspective follow camera with a 72° field of view, a 7 m boom, a 0.24 rad elevation and a focus 1.2 m above the feet. Orbit and 4–30 m zoom retain terrain/solid clearance. Judge silhouettes, foot contact, horizon composition and material scale while walking, not only from the former fixed orthographic benchmark. Camera rotation and close approach must not expose unmodeled backs, implausible joints or floating scenery. The old orthographic camera remains a historical inspection tool, not the current play direction.

### Regional composition

The expanded 1,536 × 1,536 m region retains Witness Nine and its original approaches inside a larger, continuous landscape. Ash Uplands, Glasswash, the Reed Sea and Basalt Reach each have a repairable waystation, a finite provision reserve and an outer survey witness. The [expanded coordinate plot](media/expanded-basin-plan.svg) comes directly from the atlas's 20 site anchors and 24 route polylines. It is a design diagram; actual engine views and motion determine whether the geography reads.

Four outer silhouettes give the circuits different destinations: a ring of weathered basalt needles, an iron triangulation tower, paired suspended pressure bells, and a lintelled archive of marked stone tablets. Camps use braced posts, boarded wind walls, a sheltered open floor, missing/repaired roof bays, supported cisterns, level marks and local watch lights. Their visible structure and the authoritative collision parts share one data source. The camera uses the actual underside and top of elevated roofs so their sheltered volume remains accessible.

The old enclosed Witness Nine model remains distinct from these open field shelters. The new shelters do not imply a generalized enterable-building system or production interiors. Repeated founding rocks/trees remain provisional coverage, and all new runtime-built forms require the same neutral, close-view and motion review as imported assets.

The current distant presentation extends the camera far plane to 1,400 m and keeps the four outer survey silhouettes visible to 1,250 m. One fixed 64 m grid samples the same authored landscape behind the existing moving horizon; clipping and joined edges prevent it overlapping the nearby surface. Its 10,368 triangles cast no shadows. This is wider visibility of the current geography, not more playable land or accepted high-detail scenery. Review both terrain joins, distant silhouette scale and the new framing in actual motion; previous captures do not certify this revision.

Review both outward and return journeys. The station should remain a useful orientation/return anchor, but route knowledge must not depend entirely on HUD markers. Daylight, mist and rainfall must preserve readable ground and danger. Sparse content, an abrupt region boundary, repetitive scatter or a visible mesh transition remains a defect even when the view has atmospheric appeal.

## 3. Palette and material hierarchy

| Family | Direction | Physical cue |
| --- | --- | --- |
| Basalt and shale | Charcoal, muted slate, occasional warm fracture surfaces | Broken strata, varied roughness, fine mineral deposits and readable weathered edges. |
| Brine | Desaturated mineral teal, lighter at shallow exposed margins | Depth, reflection, restrained surface motion and a distinct contact with land. |
| Timber | Grey-brown exposed faces, darker wet lower surfaces | Grain direction follows construction; end grain, fasteners and joints make sense. |
| Iron | Dark working metal with localized oxidation | Rust collects at seams and water traps; polished wear belongs at touch points. |
| Vegetation | Pale straw, grey-green, limited dark upland growth | Habitat follows salinity, moisture, shade and elevation. |
| Shelter light | Small amber source | Warmth explains a refuge and illuminates nearby surfaces; it is not a global orange wash. |
| Interface | Desaturated dark surfaces, warm light text, restrained amber/teal accents | It reads as a contemporary game interface with a field-instrument sensibility, not faux parchment. |

Avoid assigning one perfectly uniform color to each object class. Material variation must follow physical processes, not confetti noise. Surface detail should survive the target camera distance without becoming high-frequency shimmer.

## 4. Scale and anatomy

Use one engine unit as one meter. The following dimensions are review references, not a requirement that every person or building be identical.

| Reference | Target range |
| --- | --- |
| Adult human height | Approximately 1.65–1.90 m; establish a 1.75 m reference figure. |
| Human head-to-body ratio | Approximately 1:7–1:8 for the reference figure. |
| Ordinary door clear height | Approximately 1.95–2.15 m. |
| Ordinary door clear width | Approximately 0.80–1.05 m. |
| Stair rise | Approximately 0.14–0.20 m. |
| Work surface height | Approximately 0.80–1.00 m. |
| Terrain and traversal | One-metre detailed triangle surface; continuous millimetre player position. The retained two-metre rule cell is not a visible movement grid. |
| Traversable slope | Must agree with the movement rule; a visual ramp cannot conceal an impassable simulation wall. |

Characters need a plausible pelvis, rib cage, shoulder width, limb length and joint placement. Clothing must drape around those forms. A narrow head attached to rectangular blocks is not a final human asset, even if its total height is correct.

Creature review requires an anatomical reference sheet, a supported weight distribution, contact-aware locomotion, coherent joint limits and a readable species silhouette. Added horns, plates or limbs must have a purpose and a load path. The founding procedural figure and any procedural animal are scale and interaction representations until they pass those reviews.

## 5. Hybrid terrain standard

### Intended construction

- Represent traversable ground with one authoritative continuous surface. The expedition samples the same one-metre triangles used for detailed rendering; coarse distant geometry must resolve before it can contradict visible foot contact.
- Combine broad terracing with interpolated slopes so levels connect organically.
- Break contour regularity with authored masks or seeded low-frequency variation.
- Use irregular beveled rock forms for exposed strata, overhang suggestions and local silhouette breakup.
- Reserve stronger planar edges for mineral fracture and worked material. Ground suitable for walking should not resemble stair stacks everywhere.
- Keep brine contact lines consistent with height. A water plane clipping visibly through a dry safe path is a rejected scene defect.
- Use rock scale hierarchies: a few governing formations, supporting medium blocks, then sparse smaller fragments. Equal-size scattered stones read as procedural filler.

The foundation can use a heightfield and separate rock meshes. Full destructible voxel terrain, underground topology and physically simulated water are not established requirements. Add them only after the design demonstrates their value and the performance budget is measured.

### Terrain acceptance checks

1. Inspect the default gameplay view and two oblique views. No repeated cubic skyline, implausibly uniform contour or obvious asset interpenetration should dominate a frame.
2. Walk representative uphill, downhill and shoreline routes. Rendered foot contact and authoritative elevation should agree within 0.10 m on ordinary walkable surfaces.
3. Confirm that at least three elevation bands read without a grid overlay.
4. Check the visible waterline at low, intermediate and high pressure states.
5. Turn off color. Major landforms, refuge and route must remain legible through value and silhouette.

## 6. Asset production pipeline

### Source and ownership

Each production asset needs an identifiable source, creator or generator, license/provenance, intended role, dimensions, triangle count, material slots and review status. Preserve editable sources or a deterministic generation recipe. Do not commit unidentified downloaded assets.

Procedural source is valuable when it exposes meaningful parameters and produces repeatable results. A seed is not an excuse for uncontrolled visual quality. Accept selected outputs, not the generator's entire possibility space.

### Geometry

- Bevel exposed hard edges enough to catch the actual scene lighting. Inspect the result at both working and gameplay distances.
- Eliminate accidental nonmanifold surfaces, inverted normals and z-fighting.
- Place pivots at functional locations: hinges, feet, attachment points or stable bases.
- Avoid unresolved intersections in hero props, especially where a brace should transfer load.
- Separate collision from visual mesh where the visual complexity does not help play.
- Establish LODs only when the measured scene requires them. Do not substitute LOD count for a budget.

### Textures and materials

Production surfaces use a physically coherent base-color/roughness/normal workflow, with metalness where appropriate. Texture detail must agree with object scale and wear history. Metal oxide, wet stone and bare iron should not share one undifferentiated response.

Initial production targets are approximately 256 pixels/meter for ordinary environment surfaces and 512 pixels/meter for objects inspected closely. Treat these as starting budgets; reduce or increase them based on camera evidence and memory cost. Atlas related small props to avoid excessive draw calls. Reject stretched UVs, inconsistent texel density and baked highlights masquerading as material color.

The founding scene may derive variation through geometry, vertex colors and shaders. That is a testable material experiment. It does not demonstrate a completed authored texture pipeline or satisfy every production texture gate.

### Reproducibility

Keep importer settings and generated resource parameters under version control. Record the engine version. A fresh checkout must reproduce the same geometry and material assignments. New assets should include a review image at the benchmark camera and a closer material inspection image before being promoted to production status.

## 7. Lighting, atmosphere and water

The expedition changes its cool ambient field and directional shape through daylight and weather, with a warm local refuge source. The overcast founding composition remains one inspection condition. Shadows must communicate contact, elevation and structure. Fog should establish depth without concealing unfinished assets or erasing the playable routes.

Material evaluation happens under both benchmark lighting and neutral lighting. An object that works only under extreme fog or darkness is not accepted.

For the founding scene, prioritize stable shadows, correct color/exposure, believable roughness and contact over elaborate post-processing. Bloom must not bleach the lamp or interface. Ambient occlusion must not produce black halos around every object.

Water needs restrained motion and a readable shoreline. A planar implementation is acceptable as a stated foundation limit, provided it responds coherently to simulated level and does not imply implemented fluid flow. Future depth absorption, foam, wetness and reflection work must be judged against still frames and motion, not feature names.

### Current atmosphere implementation and limits

Saved fractional game time drives sun/moon direction and diurnal color; the seeded front sample drives cloud cover, mist, wind and precipitation. Ground dampness persists after rain, brine response follows the tide and shared terrain, and the refuge lamp changes its relative prominence through the day. Procedural sky, rain, foliage and water shaders are authored presentation systems; their existence does not approve realism.

Compatibility and Forward+ must be reviewed separately. The richer tier conditionally enables SSAO, glow and volumetric fog, but a toggle is not an art result. Check moving cloud/water detail for shimmer, rain for coverage and plausible direction, night for playable visibility, wetness for material-specific response, and chunk transitions for uninterrupted ground. The single water plane, authored light curve and front profiles are explicit approximations. No generated concept image or headless launch substitutes for an engine capture.

## 8. Animation and audio direction

### Animation

Movement must express mass, footing and purpose. Feet should plant, bodies should respond to slope, carried items should attach convincingly, and contact should precede reaction. Procedural transform interpolation is appropriate for early movement feedback; it is not a production locomotion set.

Real-time work needs readable tick-driven progress and a clear interruption response. Do not accept an unchanging idle as finished treatment, repair, harvesting or cooking animation. Production animation should combine purposeful work cycles with changes in posture, effort and environment.

### Sound

Sounding stays, distant signals, wind through a damaged opening, water against iron and changing footsteps should make place and condition audible. Silence is a compositional tool, not absence of an audio plan.

Threat information must remain available visually for players who cannot hear it. Do not require hearing a specific pitch to avoid an otherwise invisible lethal event. Generated tones or simple ambient synthesis are acceptable foundation experiments; they are not a final sound library. Music should leave room for local environmental evidence.

## 9. Interface and feedback

- Give direct traversal, nearby context, exact work duration, requirements, failure reason and consequences priority over decorative panels. Do not restore an Enter-to-commit dashboard.
- Use stable spatial hierarchy. Keep the environment visible while inspecting a site.
- Text should remain comfortably readable at 1920 × 1080; target body text of at least 16 px at the benchmark scale and verify the actual render.
- Status cannot rely on color alone. Pair color with words, symbols or shape.
- Distinguish selection, hover, valid destination and blocked destination.
- Preserve keyboard access for essential commands and document controls.
- A pressure forecast should display what the player knows. Make live work panels distinguishable from paused map/journal/guide overlays. Debug state belongs in a developer overlay.
- No “AAA,” “photoreal,” “production ready” or similar quality labels inside the playable interface.

The current HUD implements these priorities with borderless edge instruments over restrained gradients, three quick-use supply slots and a central prompt that hides outside useful context. Reading and pause panels fit the desktop window, dim the world and hide the ordinary HUD. Live work uses a right-hand sidebar with scrollable choices and readable costs/risks. The atlas adds a player-heading arrow and legend. Review compact-window text, keyboard focus, hover details and modal clipping in the actual renderer; this layout change does not approve provisional characters, assets or overall art quality. The [current release record](REALTIME_RELEASE_VALIDATION.md) separates source changes, inspected images and remaining acceptance.

## 10. Measurable quality gates

Passing a technical gate does not imply passing an artistic gate. Review actual output and record exceptions.

| Gate | Evidence and acceptance condition | Rejection examples |
| --- | --- | --- |
| Scale | Meter reference, human reference and door/work-surface comparison; documented dimensions. | Toy-sized buildings, oversized planks, inconsistent furniture. |
| Silhouette | Default view plus neutral close view; purpose/species readable without labels. | Generic cubes, merged limbs, unreadable mast or shelter outline. |
| Terrain | Low/mid/high water screenshots and representative route traversal. | Cubic hills, floating feet, water over visibly dry safe ground. |
| Materials | Neutral and benchmark lighting; roughness and wear tied to material and use. | Plastic stone, uniformly glossy timber, random rust. |
| Craft | Close inspection of focal props; intentional joints, edges, pivots and contact. | Z-fighting, broken normals, impossible supports, visible mesh seams. |
| Lighting | Fixed-exposure screenshots; readable subject, height and contact at gameplay zoom. | Crushed-black play space, bloom-obscured lamp, fog hiding every surface. |
| Human/creature | Reference proportions, anatomy sheet and movement review. | Procedural block body promoted to hero asset; sliding feet declared final. |
| UI | Actual 1080p capture and keyboard exercise; legible actions and reasons. | Tiny body text, unclear action cost, meaning conveyed only by color. |
| Reproducibility | Fresh import and same benchmark seed/camera/settings. | Missing resources, undocumented plugins, machine-specific paths. |
| Performance | Recorded hardware/backend/resolution, frame distribution and scene counts. | Unqualified “60 FPS” claim from a headless simulation test. |

### Review scoring

Score composition, scale/anatomy, materials, lighting/atmosphere and motion/readability from 0 to 4:

- **0:** absent or broken.
- **1:** a representation exists; conspicuous defects remain.
- **2:** coherent foundation; usable for design testing; material shortcomings are visible.
- **3:** convincing at the target camera; minor defects are tracked; suitable for a vertical-slice review.
- **4:** production benchmark accepted through close and motion review.

An asset cannot be promoted to production with a score below 3 in any relevant category or an unresolved rejection example. A score of 4 is a review outcome, not a self-awarded aspiration. The founding scene can be useful at level 2 while requiring substantial art work. State that plainly.

## 11. Benchmark capture protocol

Use the version-controlled default expedition scene and the documented default seed. Label the explicit legacy benchmark separately if it is used for historical comparison. Record commit, engine version, rendering backend, hardware or software renderer, resolution, graphics settings, simulation minute and camera transform.

Required captures:

1. Opening gameplay composition, with the normal interface visible.
2. The same composition without UI for terrain and lighting review.
3. A closer view of the gauge-house, mast and player reference.
4. The channel at an advanced pressure state.
5. A neutral material/geometry inspection when a hero asset is proposed for acceptance.
6. Outward and return route views at a regional landmark, including a chunk boundary and the authored region edge.
7. Current daylight, dusk, night and rain views with their actual time/weather and a readable HUD/map capture.

Use 1920 × 1080 as the target review resolution. A smaller or software-rendered automated capture is still useful evidence, but label it and retain the target-hardware review as an open gate. Do not pass an absent screenshot, a headless launch or a generated concept image off as an inspected in-engine result.

Quality is the desktop reference preset: full 3D resolution, 4× MSAA and a 4,096-pixel directional shadow atlas. Balanced and Performance reduce 3D resolution, edge smoothing and shadow-map resolution. Public Minimum uses 25% 3D width/height, no MSAA and **sun shadows off**, while retaining sunlight, the same geometry/materials and full-resolution interface text. This loses cast-shadow contact and terrain self-shadowing; its label and detail must say so. The 512-pixel atlas remains configured, but Minimum disables the sun's shadow pass. Other presets and fresh sessions restore shadows. Record the actual `sun_shadows_enabled` setting with each capture and timing result.

Earlier Minimum browser captures used 512-pixel sun shadows and retain that historical scope. The [shadow-pass diagnostic](../reports/realtime-shadow-pass-diagnostic/README.md) compares the change at a fixed native pose; it is not browser or production-art acceptance. A lower-tier interaction pass cannot approve Quality frame delivery or a target-hardware art tier; the exact current settings are in [BASIN_EXPANSION](BASIN_EXPANSION.md#graphics-choices).

### Performance targets and limits

The initial target is a stable 60 FPS at 1080p on a stated desktop reference machine, with a 95th-percentile frame time under 16.7 ms during a repeatable camera path. This is a target until measured. Record CPU simulation cost separately from rendering cost. A hundred simulated turns passing quickly does not establish a GPU frame-rate claim.

Capture draw calls, triangles, visible object count and memory alongside timing when the engine exposes them. Optimize the largest measured cost. Do not impose a universal triangle budget before representative assets and lighting are measured.

## 12. Current foundation asset classification

The current build uses original procedural continuous/terraced ground, irregular beveled rocks, a custom gauge-house, sounding equipment, cargo, vegetation, a rigged surveyor and static grazers. Those assets establish scale, composition, interaction and the reproducible generation path.

Their expected shortcomings include limited authored surface detail, simplified anatomy, simple motion and incomplete audio. They must remain classified as **foundation assets** until actual inspection proves otherwise. Replace poor focal assets rather than adding fog, decorative effects or more content to distract from them.

The next art milestone should improve one complete view: a convincing shelter, one anatomically credible character, one well-studied material set and the shoreline that connects them. The standard rises through visible evidence.

### M1 shelter increment

The shelter now has closed boarded gables, grain aligned with construction, localized dampness and splits, roof standing joints and a repair sheet, real half-round guttering, a supported protected cistern, a six-mark gauge and a mounted lantern. Broken and repaired connectors share the exact house origin; the runtime changes their visibility from authoritative repair state. Stored water moves a separate pointer without changing the tank mesh.

Close inspection rejected continuous rust striping and limestone that read as marble veins. The revised source localizes fastener wear and uses granular, pitted stone. Neutral captures establish geometry/material inspection; ordinary saved-clock captures establish the actual play lighting. Keep those contexts labeled and preserve the comparison in [VALIDATION](VALIDATION.md).

This increment does not approve the whole scene. Repeated masonry, a closed decorative entrance, limited interior evidence, character deformation, grazer locomotion and work animation remain visible or documented deficiencies. The original human and grazer retain provisional status. A successful state-driven gutter switch is an interaction achievement, not a substitute for the production craft gate.

### Real-time expedition classification

The new regional terrain, perspective framing, seeded atmosphere, wet surface response, bounded scenery residency and direct character projection are an implemented exploration foundation. The original GLBs retain their existing provisional classification. The larger scope does not approve human deformation, grazer motion, work contact, interiors, acoustic depth, biome variety or target-GPU performance.

`tools/render_expedition.py` captures opening, dusk, night, rain, ridge and map evidence from the current runtime. Keep automated accelerated scenarios distinct from human playtests, software-rendered timing distinct from target hardware, and technical success distinct from an art score. The production benchmark stays open until the relevant close-view, motion, material and performance gates actually pass.

### Expanded basin field architecture

`src/presentation/expedition_landmarks.gd` is the editable deterministic source for the new field structures and four outer witnesses. It reuses the original named materials and compressed embedded textures from the committed gauge-house, rock and surveyor GLBs. The source PNG archive remains excluded from runtime import. Static construction pieces are joined by material; distant sites are hidden beyond their fixed visibility distance. These measures bound render work without claiming a measured target-GPU result.

Repair state closes the visibly missing roof bays, removes torn lashings and enables a local watch lamp at night. Cistern level markers follow each camp's finite saved water. Reserve seals break when supplies are taken, and the remaining provision silhouette disappears when that cache is empty. A completed survey leaves a small ground tally. Restoration projects these saved states immediately; no render node can grant supplies or perform a repair.

The new field structures are **original foundation assets**, not approved production art. The seven-frame native review below establishes the sampled distant forms and the visible roof/cistern repair transition. Current limitations include simple planar construction, repeated material families, no contact work animation, no animated cloth or doors, simplified rock profiles, and no full interior-acoustic model. Remaining acceptance includes lighting/weather coverage at each outer structure, neutral close inspection of joints and material scale, human traversal beneath restored roofs, camera motion around the tower and archive, and a named hardware performance run. No generated illustration substitutes for those checks.

### Expanded terrain and scatter review corrections

Review of the first native expansion gallery found thin sky gaps where the 4 m visible terrain met the 16 m horizon, and repeated diagonal rows caused by correlated scenery placement samples. The horizon now joins the exact edge heights with faces in both directions, splitting spans where their height difference changes sign. This treatment adds at most **1,280 triangles** to the existing bounded horizon mesh and does not move the shared terrain or collision surface.

Outer chunks now use deterministic nonlinear integer mixing for their placement samples. The original central chunks retain their exact historical hash and surviving placement records; new outer prop footprints cannot reach inside the original region. Asset families and population targets remain unchanged. This removes the identified algorithmic row pattern without establishing natural ecology or finished landscape composition.

Focused headless regressions passed 2,920 seam checks, including rendered-triangle intersection from both sides, and 1,115 scenery checks, including actual position distribution, deterministic regeneration and original-region compatibility. The earlier [native correction run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48174924215) at `ba25e31f63b48f23aaf5ecc18ed51a0d936a06b2` passed 63 expedition input/render checks and 49 atlas-gallery checks. All seven gallery images were reviewed at 1,600 × 1,000 on Godot 4.5.1 Compatibility with llvmpipe software rendering. The sampled horizon gaps and diagonal scenery rows were corrected, Ashbound's selected catalog row was visible, and the roof/cistern state changes were correctly projected. Keep the first gallery as defect evidence and this earlier corrected gallery as evidence for these specific repairs; neither grants production art or hardware-performance approval.

The reviewed [native Quality baseline](https://github.com/dovvnloading/Endless-Survival/actions/runs/48176965559) at graphics runtime `533267ad5cfba1cccb1c05fd7d35d69f942e6f0b` passed all 63 expedition input/render checks and 49 atlas-gallery checks. All seven actual gallery images were reviewed with no functional rendering blockers in the captured views. Every capture retained the default Quality settings: 1.0 3D scale, 4× MSAA and a 4,096-pixel directional shadow atlas. The exact source, artifact and review scope are retained in [BASIN_EXPANSION_VALIDATION](BASIN_EXPANSION_VALIDATION.md#native-frames-and-browser-acceptance); close craft, motion and target-hardware approval remain open.

The historical [Performance browser run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48176978142) for that baseline exercised clean PR merge checkout `354416b108b21107caa492193ea656eccf8854b8` and passed all 30 automated interaction and persistence checks. That result covers behavior on its software-WebGL runner, not a visual score or target-GPU frame budget. Quality has observed native captures and browser startup at that revision; complete browser behavior and frame-delivery acceptance in Quality remain open. The earlier pre-preset `ba25e31` diagnostic failure, with `source_dirty: true`, retains its separate scope in the validation record.

The subsequent evidence-only `ab1a55a` browser run, using clean merge `4fe42bac`, passed eight checks before failing its first resume. All 334 frames in the measured post-selection interval exceeded 500 ms, with median window-p50 583.2 ms; the focused game correctly remained paused. The [raw failure](../reports/basin-browser-performance-failure.json) and [provenance](../reports/basin-browser-performance-failure-provenance.json) preserve that limit. [ADR-026](DECISIONS.md#adr-026-retain-the-stall-safeguard-and-provide-an-explicit-software-fallback) adds Minimum and removes redundant shader/camera work while retaining Quality settings, shared geometry and all time safeguards.

### Current fallback validation

At source `189da83aa1c997eb733d587a246a4845a3c805b1`, [native run 48185553988](https://github.com/dovvnloading/Endless-Survival/actions/runs/48185553988) passed 63 input/render and 49 atlas-gallery checks. All six ordinary and seven atlas frames were inspected at 1,600 × 1,000 on Compatibility/llvmpipe, with default Quality unchanged and no new rendering defect in those views. Recorded camera poses, positions, time and weather match the `533267ad` baseline; this is not a pixel-identity or isolated speed comparison. The [ordinary report](../reports/basin-minimum-expedition-render.json) and [atlas report](../reports/basin-minimum-atlas-render.json) retain the scenarios. Sparse distant hills/ecology, uniform material families, simple Crown forms, bright stakes, the spire tip beneath the compass and strong water highlights remain visible craft limits.

The [Minimum browser run](https://github.com/dovvnloading/Endless-Survival/actions/runs/48185562474) passed all 32 interaction and persistence checks in 396.073 seconds on clean merge `b6fc3c34d48057e17688614043e250ce69aa46f9`. Ordinary G input selected the public tier after launch and reload; actual browser images preserve the full-resolution interface. The [raw report](../reports/basin-browser-minimum.json) and [frame analysis](../reports/basin-browser-minimum-frame-analysis.json) record 133 complete measured windows containing 532 frames: 3.67 FPS, median window-p50 266.6 ms and maximum gap 350 ms, with no gap above 500 ms after excluding only the overlapping deliberate-stall interval. The induced 766.7 ms stall still paused correctly. This establishes functional software-WebGL behavior on that runner, not smooth play, target-GPU performance, a measured shader-only gain or production-art approval. The [provenance manifest](../reports/basin-minimum-ci.json) binds the current source and retained evidence.
