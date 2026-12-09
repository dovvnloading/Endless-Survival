# Resize attachment evidence

This small native fixture reproduces the browser screenshot's black side gutters
and verifies the deferred resize callback that removes them. It is retained
diagnostic evidence, not an additional validation gate. The actual browser PNG
edge checks in `tools/test_expedition_browser.py` remain the regression gate.

## Recorded result

Both variants resize from 1280 × 800 to 1024 × 720 and back to 1280 × 800. The
synchronous listener leaves approximately 72-pixel black side gutters; the
`CONNECT_DEFERRED` listener fills the screen to both edges. In both variants,
the window size, content scale size and visible rectangle report 1280 × 800.
Those properties alone therefore cannot detect this screen attachment defect.

| Listener | Left pixel at (8, 400) | Right pixel at (1271, 400) | Result |
| --- | --- | --- | --- |
| Synchronous | Black | Black | Original defect reproduced |
| Deferred | Green `(0.098, 0.698, 0.2, 1)` | Green `(0.098, 0.698, 0.2, 1)` | Both edges filled |

`report.json` is the unmodified observed output. The process exited 0 with
`reproduced: true` and `fixed: true`. The two native screen captures were also
inspected directly.

## Execution and source identity

- Engine: Godot Standard `4.5.1.stable.official.f62fdbde1`.
- Display: X11 through Xvfb, screen 0 at 1600 × 1000, 24-bit color.
- Renderer: OpenGL 4.5 Compatibility; Mesa 25.0.7-2+deb13u1;
  llvmpipe (LLVM 19.1.7, 256 bits), with `LIBGL_ALWAYS_SOFTWARE=1`.
- Workspace execution session: `42647`. Xvfb and the Godot process were launched
  in the same execution namespace, with `DISPLAY=127.0.0.1:99`; a display server
  from a previous isolated execution was not reused.
- Repository baseline when recorded: `683ea8713f5dfabf6839518bb4ee6be8cba15c7d`,
  with the resize correction under development. The fixture loads no game scene
  and does not depend on the modified game code.
- `probe.gd` is a byte-for-byte copy of the executed fixture. SHA-256:
  `8c1ea1ec6e8d06622c4a0eed4cc177834b53747dd9b94cb7aa122428c01b06e5`.
- `report.json` SHA-256:
  `71608515b633aab17c51f9ee966d8e9e67d0027cc6a4042c591f9b6be5f435ae`.

The fixture displays one solid green `ColorRect`, runs its own synchronous and
deferred listeners, and reads the actual screen with
`DisplayServer.screen_get_image(0)`. It advances five rendered frames after each
resize before sampling. It does not start the expedition, deliver simulation
time, alter a saved state, or measure game performance. This software-rendered
fixture establishes the resize mechanism; it is not a full-game or hardware
acceptance capture.

## Reproduce

From the repository root, with the pinned engine bootstrapped and a working X11
display of at least 1280 × 800:

```sh
mkdir -p reports/local/resize-probe
tools/.cache/godot-4.5.1/Godot_v4.5.1-stable_linux.x86_64 \
  --path . --resolution 1280x800 --audio-driver Dummy \
  --rendering-method gl_compatibility \
  --script reports/realtime-resize-probe/probe.gd
```

On a Linux machine with standard Xvfb installed, the Godot command can instead
be prefixed with `xvfb-run -s '-screen 0 1600x1000x24'`. Launch the display and
engine together when the execution environment isolates process namespaces.
Do not add Godot's `--headless` option: this fixture must inspect the presented
screen. Output goes to `reports/local/resize-probe/`, leaving the retained
`report.json` unchanged.

## Pinned engine ordering

In Godot 4.5.1, [`Window::_update_viewport_size`, line 1190](https://github.com/godotengine/godot/blob/4.5.1-stable/scene/main/window.cpp#L1190)
computes the attachment rectangle, calls
[`_set_size` at line 1310](https://github.com/godotengine/godot/blob/4.5.1-stable/scene/main/window.cpp#L1310),
then calls
[`viewport_attach_to_screen` at line 1313](https://github.com/godotengine/godot/blob/4.5.1-stable/scene/main/window.cpp#L1313).
[`Viewport::_set_size`, line 1064](https://github.com/godotengine/godot/blob/4.5.1-stable/scene/main/viewport.cpp#L1064)
emits
[`size_changed` at line 1126](https://github.com/godotengine/godot/blob/4.5.1-stable/scene/main/viewport.cpp#L1126).

Changing content scale synchronously inside that signal nests another viewport
update, after which the outer call reattaches its stale rectangle. Deferring the
scaling callback lets the outer attachment finish before applying the new
content size.
