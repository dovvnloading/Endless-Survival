# Sun-shadow pass diagnostic

This bounded native ON/OFF/ON experiment found a measurable cost reduction when
the sun's dynamic shadow pass was disabled. It supports investigating an explicit
Minimum-only visual tradeoff; it does **not** establish a SwiftShader gain or
browser release acceptance.

The script, raw report, provenance and three PNGs are byte-for-byte copies of the
completed diagnostic on source `d3868e40d196b9c3b9c3194a2162174d447484ad`, before
any production Minimum shadow-pass change. The source script is retained here
as `shadow-pass-probe.gd`; the historical command in `provenance.json` names its
original ignored location.

## Observed results

Godot Standard 4.5.1, official `f62fdbde1`, ran Compatibility rendering on native
X11/llvmpipe at the paused opening and 1280 × 800. Each block used eight warm-up
frames followed by 32 measured frames. Timings span a process-frame await through
the corresponding completed draw; warm-up, capture and report writes are excluded.

| Sun shadows | Mean frame | p50 | p95 | Draw calls | Primitives |
| --- | ---: | ---: | ---: | ---: | ---: |
| On, before | 115.297 ms | 115.972 ms | 123.941 ms | 212 | 441,051 |
| Off | 76.914 ms | 76.237 ms | 84.338 ms | 113 | 227,539 |
| On, return | 96.730 ms | 95.847 ms | 109.627 ms | 212 | 441,051 |

The off block's mean was 33.3% below the first on control and 20.5% below the
return control. Unlike the earlier 512/256-atlas experiment, it was faster than
both controls and removed substantial rendering work. Engine primitive counters
include repeated rendering passes, not just unique geometry.

## Controlled scope and visual cost

Only `sun.shadow_enabled` changed. The requested atlas stayed at 512 with full
shadow depth; 0.25 3D scale, antialiasing, other light parameters, caster flags,
geometry, camera and UI remained fixed. Configuration and complete saved-state
checks passed. No simulation steps were delivered. Normal cosmetic idle/shader
animation continued, and all three matched-view PNGs were inspected directly.

The off image visibly changes terrain lighting and removes dynamic shadows.
This is a real presentation tradeoff, not a quality-neutral optimization. The
native timings cannot be extrapolated into a SwiftShader speedup, smooth browser
play or target-hardware performance. No runtime source, public preset or 500 ms
stall safeguard was modified by this diagnostic.

`provenance.json` records the unchanged before/after runtime source SHA-256
`7381e55e886801266fa35ef4e8e892df93bf42d5e06f605606e20768f32342e2`, the executed
script hash and each report/image hash. The dirty-worktree flag includes pending
documentation/evidence; runtime inputs stayed unchanged. Any production change
requires its own functional and actual browser validation.
