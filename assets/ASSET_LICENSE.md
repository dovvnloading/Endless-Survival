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

## Review status

These are original **benchmark assets**, not approved production hero assets.
The surveyor has correctly scaled major anatomical masses and an original small
armature with idle/walk cycles. Its rigid skinning, clothing and facial detail
must pass a separate animation and character review before production use. The
grazer is a static mesh and requires an authored locomotion rig. The house door
and windows are fixed scenery; no enterable building system is implied.

Quality acceptance is governed by `docs/ART_BIBLE.md`, including actual in-engine
renders at the gameplay camera and a close inspection of representative assets.
