# Bounded rendering diagnostics

These are retained investigations of the failed Minimum/SwiftShader publication
run. They did **not** demonstrate a material benefit from either a camera-cache
change or reducing the public shadow atlas to 256. No production setting,
simulation rule, test gate or 500 ms stall safeguard was changed as a result.

The scripts, reports, shadow provenance and three PNGs are byte-for-byte copies
of their original diagnostic outputs. Both investigations used Godot Standard
4.5.1, official engine `f62fdbde1`, and source revision
`d3868e40d196b9c3b9c3194a2162174d447484ad`. These are diagnostic fixtures, not
additional release gates or target-hardware acceptance.

## CPU probe

`cpu-probe.gd` and `cpu-report.json` measure native headless calls at the authored
opening, using 16 warm-ups followed by 160 calls per case. The complete saved
simulation snapshot remained unchanged; no simulation steps were delivered.

| Call | p50 | p95 |
| --- | ---: | ---: |
| Unchanged-opening camera follow | 1.402 ms | 1.866 ms |
| Complete unchanged-opening projection | 1.644 ms | 2.699 ms |
| HUD refresh | 0.305 ms | 0.431 ms |

The report also retains orbit and changing-focus cases. These CPU timings do not
identify the camera as the cause of roughly 500 ms browser frames. They contain
no rendered-frame, WebAssembly or SwiftShader measurement.

## Shadow atlas A/B/A

`shadow-atlas-probe.gd`, `shadow-atlas-ab.json` and
`shadow-atlas-provenance.json` retain one native Compatibility/llvmpipe sequence
at the paused opening and 1280 × 800. Each block has eight warm-up frames and
32 measured awaited frames.

| Requested atlas | Mean | p50 | p95 |
| --- | ---: | ---: | ---: |
| 512, before | 105.183 ms | 104.646 ms | 114.039 ms |
| 256 | 116.180 ms | 112.663 ms | 133.474 ms |
| 512, return control | 127.683 ms | 122.894 ms | 158.754 ms |

Minimum's 0.25 3D scale, full shadow depth, lights, casters, geometry, camera and
UI were retained. Every block reported 212 draw calls and 441,051 primitives;
state and configuration checks passed. Normal cosmetic idle/shader animation
continued. All three matched-view PNGs were inspected directly.

The 256 result lies between two materially different 512 controls. Temporal
variation prevents attributing a useful gain to 256, so this result does not
justify reducing the public preset's quality. Native llvmpipe timings also do
not establish a SwiftShader gain.

The shadow provenance records unchanged before/after runtime source SHA-256
`7381e55e886801266fa35ef4e8e892df93bf42d5e06f605606e20768f32342e2` and all image
hashes. Its historical command path identifies the original ignored harness;
the retained copy is `shadow-atlas-probe.gd`. The dirty-worktree flag includes
pending documentation/evidence; runtime inputs were unchanged. The CPU report
records its declared source revision, without claiming the shadow probe's
separate before/after fingerprint procedure.
