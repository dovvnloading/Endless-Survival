# Asset provenance and rights

All meshes and texture images in this directory were created specifically for
**Endless Survival** from the procedural source in `tools/generate_assets.py`.
They contain no purchased assets, downloaded artwork, photographic textures,
third-party character models or generated image-service output.

Copyright © 2026 Endless Survival contributors. The repository owner determines
the project's distribution license. This file records provenance and does not
independently grant a public asset-reuse license.

Blender is a build-time tool. The game consumes committed glTF 2.0 binary
(`.glb`) exports and does not bundle Blender. Materials use original 512×512 color, tangent-normal and roughness
textures. Texture images are embedded in the GLBs for portable imports; source
PNGs remain in `assets/textures/` for inspection and future rebaking. That source
folder carries `.gdignore` to avoid importing duplicate images into the runtime;
the GLBs embed the textures they use. Committed `.glb.import` sidecars pin
Godot 4.5.1 to `gltf/embedded_image_handling=2` (Embed as Basis Universal),
keeping compressed texture resources inside the imported scene rather than
extracting duplicate PNGs beside each model. This is the engine
[documented import mode](https://docs.godotengine.org/en/4.5/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html).
The pinned engine source defines the numeric enum in
[`gltf_state.h`](https://github.com/godotengine/godot/blob/4.5.1-stable/modules/gltf/gltf_state.h).

`assets/manifest.json` records the deterministic source seed, generator version,
SHA-256 digests, geometry counts, material slots, bounds in meters and provisional
quality status. Counts are source geometry counts; imported/rendered counts may
increase when vertices split at UV seams and hard normals.

## Rebuild

From the repository root, with Blender 4.3.2 installed:

```sh
blender --background --factory-startup --python tools/generate_assets.py
```

The workshop replaces its own generated models, textures and manifest. It does
not edit authored scenes or game logic. A different Blender/glTF exporter version
can change binary serialization. Compare both manifest structure and rendered
results before accepting an engine or asset-tool upgrade.

## Station catchment assembly

The gauge-house revision adds closed sloped gable boards, selected split board
ends, load-bearing joints, physically scaled timber/roof UV mapping, a fitted
sheet repair, and a half-round eave catchment feeding a closed wall reservoir.
Original vertex colors carry broad dampness and per-piece age; the PBR images
remain editable source maps. The zinc map uses restrained oxide bloom; localized
iron-red corrosion is authored around the old repair fasteners. These are original
procedural geometry and surface choices, not photographic or downloaded sources.
The shared limestone source was also revised from conspicuous veining to subtle
granular pores; both the station plinth and the mast footings use that map.

`gauge_house.glb`, `gutter_broken.glb` and `gutter_repaired.glb` use the **same
house origin, scale and facing**. Instantiate both connector variants at the
house transform and show exactly one from authoritative repair state. The broken
connector hangs away from the fixed screened inlet; the repaired connector joins
it with retaining bands. No simulation state or collection behavior is embedded
in these art files.

The closed reservoir occupies approximately house-local X=1.81–2.53 m,
Z=−2.86…−2.14 m. Its mounting hardware stays within X=1.795–2.552 m; the tap
reaches Z=−2.984 m. It clears the door jamb and is supported above the porch by
triangulated corbels anchored into the station timber. The capacity is six
abstract canteen measures; no physical liter capacity is asserted.

The house preserves one additional mesh node, `CisternLevelMarker`. Keep its
authored X/Z and set its local Godot Y to `0.95 + 0.10 * stored_measures`, with
stored measures in 0–6. Its exported position represents empty. Six fixed ticks
mark Y=1.05…1.55 m. All other static house pieces are joined by material; the
pointer adds one tiny mesh draw, without transparent water geometry.

The generator assigns asset-local mesh datablock names. This prevents Blender's
global primitive numbering from changing unrelated GLB metadata when an earlier
asset gains construction detail. The first rebuild after this naming change
updates metadata on existing assets without changing their geometry or materials.
The shared limestone image change described above is an intentional exception;
unmodified mesh geometry can also serialize with a different triangle order.

## Watch lantern

`watch_lantern.glb` is an original compact wall fixture for the refuge light. It
uses the existing oxidized iron maps for its rain hood, oil cup, guard and bracket,
with two constant materials for restrained clear glazing and the small warm
emissive wick. It adds no texture pack and contains no light node.

The lantern is approximately 0.252 m wide and 0.445 m tall. Its origin is at the
wick/native light center, with front −Z. The bracket reaches 0.405 m behind the
origin along +Z. Mount it at house-local `(0, 2.05, -2.35)` with the house's scale
and yaw; the current Witness Nine mount is world `(-8, 4, -3.65)`, yaw PI. The wall
plate then meets the front-wall construction. Illumination remains the native
OmniLight in presentation; the art file supplies a visible source, not a second
lighting system. Integrated day/night captures must assess the emissive core's
readability and restraint before visual acceptance.

## Review status

These are original **benchmark assets**, not approved production hero assets.
The surveyor has correctly scaled major anatomical masses and an original small
armature with idle/walk cycles. Its rigid skinning, clothing and facial detail
must pass a separate animation and character review before production use. The
grazer is a static mesh and requires an authored locomotion rig. The house door
and windows are fixed scenery; no enterable building system is implied.

Quality acceptance is governed by `docs/ART_BIBLE.md`, including actual in-engine
renders at the gameplay camera and a close inspection of representative assets.

## Expedition runtime geometry and materials

The real-time expedition adds original procedural source in
`src/presentation/expedition_view.gd`, `expedition_terrain.gd` and the
`expedition_*.gdshader` files. These sources generate bounded terrain meshes,
height-clipped water, route stakes, grass blades, bent winter-reed stems, local
rain and the changing sky. Their deterministic construction is their editable
source; no new downloaded textures, external meshes or binary asset pack is used.

The expedition's fine reed scatter uses a 96-triangle procedural stem-and-blade
mesh with muted, wind-driven material response. The original 772-triangle
`reed_clump.glb` and its generator remain unchanged for the historical scene.
Replacing that scatter corrects a bright angular silhouette and redundant shadow
passes observed in the first expedition captures; it does not promote the new
geometry or any existing asset to production approval.

## Expanded basin field structures

The new waystations, provision reserves and four outer survey witnesses are
original runtime-built geometry authored for this increment in
`src/presentation/expedition_landmarks.gd`. The physical component dimensions,
footprints and heights are defined in `src/content/expedition_world.gd`, while
`src/content/expedition_atlas.gd` supplies their exact authored site positions.
These source files are their editable construction recipe; there is no imported
third-party model, asset-store pack or generated image-service artwork.

The structures reuse named original material resources from `gauge_house.glb`,
`rock_01.glb` and `surveyor.glb`: waterlogged ash, split heartwood, oxidized iron,
weathered zinc, basalt lamination, chalk limestone and tanned leather. Material
settings are copied while sharing the existing embedded compressed textures.
The archival `assets/textures/` PNG folder remains `.gdignore`d, and this work
adds no duplicate runtime texture pack. Existing GLB files and their source
manifest digests are unchanged.

Open waystations use 7.4 m roof footprints over clear 3 m-radius shelter areas,
braced 3.6 m posts, missing/repaired roof bays and 1.95 m protected cisterns.
Supply reserves are raised slatted containers with finite-stock seals. Outer
survey structures include 5.8–9.2 m basalt needles, an approximately 12.3 m
triangulation mast assembly, a 6.6 m bell frame and a 5.8 m lintelled stone
archive. Heights and collision envelopes are authored gameplay geometry, not
structural-engineering certification. Simple surfaces, motion and contact remain
provisional under the art bible's acceptance gates.

`tools/plot_expanded_basin.py` reproducibly draws
`docs/media/expanded-basin-plan.svg` from the atlas constants. The diagram's
coordinates and route lines are exact; district color areas are schematic. It
is original documentation artwork, not a game screenshot. This provenance entry
does not grant a new reuse license or promote any new asset to production status.
