#!/usr/bin/env python3
"""Exercise the real exported expedition in an isolated Chromium profile.

Requires the optional Python Playwright package and its installed Chromium, or
an explicit --chromium executable. Run validate.py and export_web.py first.
This uses ordinary keyboard/mouse input,
the existing page toolbar, real downloads and the file input. It observes the
isolated profile's IndexedDB save read-only before reloading. It never edits
gameplay state or adds a mutable testing bridge. Results are software-WebGL
automation evidence, not a human session or reference-hardware acceptance.
"""
from __future__ import annotations

import argparse
import base64
from contextlib import ExitStack
from datetime import datetime, timezone
from functools import partial
import hashlib
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
import math
import os
from pathlib import Path
import re
import shutil
import sys
import threading
import time

from bootstrap import ROOT, isolated_environment
from export_web import read_build_info, shell_configuration, source_identity


class BrowserFailure(RuntimeError):
    """An observed browser acceptance check failed."""


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, format: str, *args: object) -> None:
        pass


def sha256(path: Path) -> str:
    result = hashlib.sha256()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            result.update(block)
    return result.hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--directory", type=Path, default=ROOT / "build/web")
    parser.add_argument("--output", type=Path, default=ROOT / "reports/local/atlas-browser")
    parser.add_argument("--chromium", type=Path, help="Optional executable override; otherwise use Playwright's installed browser")
    parser.add_argument("--quality", choices=("quality", "balanced", "performance", "minimum"), default="quality",
                        help="Select the ordinary session graphics preset with G while paused; default: quality")
    parser.add_argument("--timeout", type=int, default=180)
    args = parser.parse_args()
    if args.timeout <= 0:
        parser.error("--timeout must be a positive number of seconds")
    output = args.output.resolve()
    folder = args.directory.resolve()
    output.mkdir(parents=True, exist_ok=True)
    report: dict = {
        "status": "failed", "checks": [], "console": [], "page_errors": [],
        "progress": [], "frame_samples": [], "pending_condition": "initialize runner",
        "started_at": datetime.now(timezone.utc).isoformat(),
        "viewport": {"width": 1280, "height": 800},
        "requested_quality": args.quality, "quality_selections": [],
        "scope": "Automated Chromium software-WebGL interaction, not human or target-GPU acceptance.",
        "open_acceptance": [
            "Human expedition balance and sustained target-hardware frame delivery",
            "Native exported executables and broader browser/OS coverage",
            "Operating-system window focus and real hidden-tab throttling",
            "Production animation, materials, audio and accessibility review",
        ],
    }
    server = None
    context = None
    page = None
    previous_tempdir = os.environ.get("TMPDIR")
    started = time.monotonic()
    try:
        from playwright.sync_api import TimeoutError as PlaywrightTimeoutError, sync_playwright
        if args.chromium is not None and not args.chromium.is_file():
            raise BrowserFailure("--chromium must point to an installed Chromium executable.")
        if not (folder / "index.html").is_file():
            raise BrowserFailure("No browser export exists. Run tools/export_web.py first.")
        current_source = source_identity()
        report["revision"] = current_source["source_revision"]
        report["source_dirty"] = current_source["dirty"]
        report["source_sha256"] = current_source["source_sha256"]
        build_info = read_build_info(folder)
        if any(build_info[key] != value for key, value in current_source.items()):
            raise BrowserFailure("Browser export source identity differs from this checkout; rebuild before acceptance.")
        shell_config, _, _ = shell_configuration((folder / "index.html").read_text(encoding="utf-8"))
        payload_name = build_info["payload"]["path"]
        if shell_config.get("mainPack") != payload_name or (folder / "index.pck").exists():
            raise BrowserFailure("Browser shell does not select its content-addressed real-time pack.")
        report["build_info"] = build_info
        report["build_hashes"] = {name: sha256(folder / name)
                                  for name in (payload_name, "index.wasm", "site.js", "index.html", "build-info.json")}
        server = ThreadingHTTPServer(("127.0.0.1", 0), partial(QuietHandler, directory=str(folder)))
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        url = f"http://127.0.0.1:{server.server_port}/"

        def progress(condition: str) -> None:
            report["pending_condition"] = condition
            record = {"condition": condition, "elapsed_seconds": round(time.monotonic() - started, 3),
                      "observed_at": datetime.now(timezone.utc).isoformat()}
            report["progress"].append(record)
            print("BROWSER PROGRESS: " + json.dumps(record), flush=True)

        def check(ok: bool, description: str, **evidence: object) -> None:
            report["checks"].append({"description": description, "passed": bool(ok), **evidence})
            print(("PASS: " if ok else "FAIL: ") + description, flush=True)
            if not ok:
                report["pending_condition"] = "Assertion: " + description
                raise BrowserFailure(description)

        def capture_failure() -> None:
            # ExitStack invokes this before sync_playwright stops its browser.
            # Keep each diagnostic bounded and preserve the original failure.
            if report["status"] == "passed" or page is None or page.is_closed():
                return
            evidence: dict = {"pending_condition": report["pending_condition"],
                              "observed_at": datetime.now(timezone.utc).isoformat(),
                              "captured_before_browser_teardown": True, "errors": []}
            try:
                status = page.locator("#watch-status")
                evidence["status_text"] = status.inner_text(timeout=2000)
                evidence["status_attributes"] = {
                    key: status.get_attribute("data-" + key, timeout=2000)
                    for key in ("paused", "pause-kind", "minute", "position", "alive", "mode", "graphics-quality", "sun-shadows-enabled")
                }
                evidence["body_game"] = page.locator("body").get_attribute("data-game", timeout=2000)
                evidence["focused_element_id"] = page.locator(":focus").get_attribute("id", timeout=2000)
            except Exception as error:
                evidence["errors"].append("DOM observation: " + str(error))
            if report["frame_samples"]:
                evidence["latest_frame_sample"] = report["frame_samples"][-1]
            try:
                page.screenshot(path=str(output / "failure.png"), timeout=30000)
                evidence["screenshot"] = "failure.png"
            except Exception as error:
                evidence["errors"].append("Failure screenshot: " + str(error))
            report["failure_observation"] = evidence

        def collect_console(message) -> None:
            prefix = "EXPEDITION_FRAME_SAMPLE "
            if message.text.startswith(prefix):
                try:
                    sample = json.loads(message.text[len(prefix):])
                    # Each navigation reports at most 360 windows; retain the
                    # initial timeline as well as the later reload, never a tail.
                    if len(report["frame_samples"]) < 720:
                        report["frame_samples"].append(sample)
                    print("BROWSER FRAME SAMPLE: " + json.dumps(sample), flush=True)
                    return
                except (TypeError, ValueError):
                    pass
            report["console"].append({"kind": message.type, "text": message.text})

        # Chromium puts its Unix SingletonSocket below TMPDIR. The descriptive
        # reports path exceeds Linux's 108-byte socket-address limit on CI, so
        # both the Playwright driver and browser use this short ignored folder.
        temporary = ROOT / "build/t"
        socket_path = temporary / "org.chromium.Chromium.XXXXXX/SingletonSocket"
        socket_bytes = len(os.fsencode(socket_path))
        if sys.platform == "linux" and socket_bytes >= 108:
            raise BrowserFailure(f"The checkout path is too long for Chromium's temporary socket ({socket_bytes} bytes); use a shorter checkout path.")
        temporary.mkdir(parents=True, exist_ok=True)
        report["temporary_directory"] = str(temporary)
        report["expected_socket_path_bytes"] = socket_bytes
        os.environ["TMPDIR"] = str(temporary)
        with sync_playwright() as playwright, ExitStack() as diagnostics:
            executable = args.chromium.resolve() if args.chromium else Path(playwright.chromium.executable_path)
            if not executable.is_file():
                raise BrowserFailure("Chromium is unavailable. Run python3 -m playwright install chromium or supply --chromium.")
            report["browser_executable"] = str(executable)
            profile = output / "profile"
            # This directory belongs only to this test; every run starts clean.
            if profile.exists():
                shutil.rmtree(profile)
            environment = isolated_environment()
            environment["TMPDIR"] = str(temporary)
            progress("Launch isolated Chromium with software WebGL")
            context = playwright.chromium.launch_persistent_context(
                str(profile), executable_path=str(executable), headless=True,
                accept_downloads=True, viewport=report["viewport"],
                env=environment,
                args=["--no-sandbox", "--disable-dev-shm-usage", "--disable-background-networking",
                      "--disable-breakpad", "--disable-crash-reporter", "--use-gl=angle",
                      "--use-angle=swiftshader", "--enable-unsafe-swiftshader"],
            )
            report["browser"] = context.browser.version if context.browser else "Chromium persistent context"
            page = context.pages[0]
            diagnostics.callback(capture_failure)
            page.set_default_timeout(args.timeout * 1000)
            page.on("console", collect_console)
            page.on("pageerror", lambda error: report["page_errors"].append(str(error)))
            # Observe browser frame delivery without a game command or global
            # testing API. Windows cover at least one second and retain p50/p95,
            # maximum gaps, ready/paused status and focus from initial loading.
            page.add_init_script("""(() => {
                const navigation = Date.now();
                const start = performance.now();
                let previous = start;
                let windowStart = start;
                let samples = [];
                let windows = 0;
                const frame = now => {
                    samples.push(now - previous);
                    previous = now;
                    if (now - windowStart >= 1000) {
                        samples.sort((a, b) => a - b);
                        const status = document.getElementById('watch-status');
                        const active = document.activeElement;
                        const rounded = value => Math.round(value * 1000) / 1000;
                        const count = samples.length;
                        console.debug('EXPEDITION_FRAME_SAMPLE ' + JSON.stringify({
                            navigation_id: navigation, observed_at_ms: Date.now(),
                            since_navigation_ms: rounded(now - start), window_ms: rounded(now - windowStart),
                            frames: count, p50_gap_ms: rounded(samples[Math.floor((count - 1) * 0.50)]),
                            p95_gap_ms: rounded(samples[Math.floor((count - 1) * 0.95)]),
                            max_gap_ms: rounded(samples[count - 1]),
                            gaps_over_500ms: samples.filter(value => value > 500).length,
                            game: document.body ? document.body.dataset.game : null,
                            published_paused: status ? status.dataset.paused : null,
                            published_graphics_quality: status ? status.dataset.graphicsQuality : null,
                            published_sun_shadows_enabled: status ? status.dataset.sunShadowsEnabled : null,
                            document_has_focus: document.hasFocus(), document_hidden: document.hidden,
                            active_element: active ? (active.id || active.tagName) : null
                        }));
                        samples = [];
                        windowStart = now;
                        windows += 1;
                    }
                    if (windows < 360 && now - start < 900000) requestAnimationFrame(frame);
                };
                requestAnimationFrame(frame);
            })();""")
            progress("Load local export shell and finish its network requests")
            page.goto(url, wait_until="networkidle")
            check(page.locator('meta[name="game-revision"]').get_attribute("content") == build_info["source_revision"]
                  and page.locator('meta[name="game-source-dirty"]').get_attribute("content") == str(build_info["dirty"]).lower()
                  and page.locator("#build-revision").inner_text() == build_info["source_revision"][:7] + (" · modified" if build_info["dirty"] else ""),
                  "The launch page identifies the exact exported source revision and modified state")
            check(page.evaluate("GODOT_CONFIG.mainPack") == payload_name
                  and page.evaluate("GODOT_CONFIG.fileSizes[GODOT_CONFIG.mainPack]") == build_info["payload"]["bytes"],
                  "The actual browser shell requests its content-addressed resource pack", payload=payload_name)

            def summary() -> dict:
                progress("Read the accessible browser status")
                return page.locator("#watch-status").evaluate("node => ({...node.dataset})")

            def wait_paused(value: bool = True) -> None:
                progress("Await published paused=" + str(value).lower())
                page.wait_for_function("value => document.querySelector('#watch-status').dataset.paused === String(value)", arg=value)

            def focus_canvas() -> None:
                # The centre of the canvas can contain Resume or a chart point.
                # Its left gutter is outside the game panels; halfway down also
                # clears the paused browser toolbar now overlaying the top edge.
                progress("Click the safe canvas gutter to return focus")
                middle = page.locator("#canvas").evaluate("canvas => canvas.clientHeight / 2")
                page.locator("#canvas").click(position={"x": 8, "y": middle})
                progress("Await document focus with canvas as the active element")
                page.wait_for_function("document.hasFocus() && document.activeElement === document.getElementById('canvas')")

            def published_status() -> dict:
                # The bridge publishes every 250 ms. A cached data-paused value
                # can predate a blur or input, so wait for its next actual write
                # instead of guessing a delay or toggling an already changed UI.
                progress("Await the next actual paused-status publication")
                return page.locator("#watch-status").evaluate("""(node, timeoutMs) => new Promise((resolve, reject) => {
                    const observer = new MutationObserver(() => {
                        observer.disconnect();
                        clearTimeout(timer);
                        resolve({...node.dataset});
                    });
                    const timer = setTimeout(() => {
                        observer.disconnect();
                        reject(new Error('The game did not publish a fresh browser status.'));
                    }, timeoutMs);
                    observer.observe(node, {attributes: true, attributeFilter: ['data-paused']});
                })""", arg=args.timeout * 1000)

            def pause() -> None:
                focus_canvas()
                if published_status().get("paused") != "true":
                    progress("Press Escape to pause")
                    page.keyboard.press("Escape")
                wait_paused()

            def resume() -> None:
                focus_canvas()
                if published_status().get("paused") == "true":
                    progress("Press Escape to resume")
                    page.keyboard.press("Escape")
                wait_paused(False)

            def export_snapshot(name: str) -> dict:
                export_button = page.locator('[data-action="export"]')
                if not export_button.is_visible():
                    # The map, journal and guide keep their headings clear of
                    # browser chrome. Use its ordinary keyboard access without
                    # closing the current paused interface.
                    focus_canvas()
                    progress("Reveal browser session controls with Shift+Tab")
                    page.keyboard.press("Shift+Tab")
                    export_button.wait_for(state="visible")
                progress("Download portable snapshot " + name)
                with page.expect_download() as download_info:
                    export_button.click()
                path = output / (name + ".json")
                progress("Preserve downloaded snapshot " + name)
                download_info.value.save_as(path)
                data = json.loads(path.read_text(encoding="utf-8"))
                if "state" not in data:
                    raise BrowserFailure("Portable export did not contain a complete state envelope.")
                return data

            def import_file(name: str) -> None:
                progress("Select portable import " + name)
                page.locator("#watch-file").set_input_files(str(output / (name + ".json")))
                progress("Await successful portable import response")
                page.locator("#toast").filter(has_text="Watch restored.").wait_for(state="visible")

            def wait_persisted(digest: str) -> None:
                # Godot's saved-file toast precedes its asynchronous IDBFS sync.
                # Observe the pinned template's durable FILE_DATA record using
                # read-only transactions; never call its internal sync/state API.
                predicate = """async expected => {
                    for (const info of await indexedDB.databases()) {
                        if (info.name !== '/userfs') continue;
                        const db = await new Promise((resolve, reject) => {
                            const request = indexedDB.open(info.name);
                            request.onsuccess = () => resolve(request.result);
                            request.onerror = () => reject(request.error);
                            request.onupgradeneeded = () => {
                                request.transaction.abort();
                                reject(new Error('The observed save database disappeared.'));
                            };
                        });
                        try {
                            if (!db.objectStoreNames.contains('FILE_DATA')) continue;
                            const stored = await new Promise((resolve, reject) => {
                                const transaction = db.transaction('FILE_DATA', 'readonly');
                                const request = transaction.objectStore('FILE_DATA').openCursor();
                                request.onerror = () => reject(request.error);
                                request.onsuccess = () => {
                                    const cursor = request.result;
                                    if (!cursor) { resolve(false); return; }
                                    if (String(cursor.key).endsWith('/rill-expedition.json')) {
                                        try {
                                            const text = new TextDecoder().decode(cursor.value.contents);
                                            resolve(JSON.parse(text).sha256 === expected);
                                        } catch (_) { resolve(false); }
                                    } else { cursor.continue(); }
                                };
                            });
                            if (stored) return true;
                        } finally { db.close(); }
                    }
                    return false;
                }"""
                try:
                    progress("Await exact midtask digest in existing IndexedDB /userfs FILE_DATA")
                    page.wait_for_function(predicate, arg=digest, polling=100, timeout=args.timeout * 1000)
                except PlaywrightTimeoutError as error:
                    raise BrowserFailure(f"The exact midtask save did not reach /userfs FILE_DATA within {args.timeout} seconds; reload was withheld.") from error
                report["persistent_save"] = {"database": "/userfs", "store": "FILE_DATA",
                                             "file": "rill-expedition.json", "sha256": digest, "confirmed": True}

            def state_ticks(state: dict) -> int:
                return state["minute"] * 40 + state["exploration"]["tick"]

            def select_quality(name: str, before: dict) -> None:
                order = ("quality", "balanced", "performance", "minimum")
                status = published_status()
                current = status.get("graphicsQuality", "")
                check(current in order and status.get("paused") == "true",
                      "Graphics selection begins from a recognized paused browser state", current_quality=current)
                check(current == "quality", "A fresh browser session retains the default Quality preset", stage=name)
                check(status.get("sunShadowsEnabled") == "true",
                      "A fresh browser session retains actual Quality sun shadows", stage=name,
                      observed_sun_shadows_enabled=status.get("sunShadowsEnabled"))
                initial_quality = current
                initial_sun_shadows = status.get("sunShadowsEnabled") == "true"
                presses = 0
                for _ in range(len(order)):
                    if current == args.quality:
                        break
                    expected = order[(order.index(current) + 1) % len(order)]
                    focus_canvas()
                    progress("Press ordinary G to select graphics preset " + expected)
                    page.keyboard.press("g")
                    presses += 1
                    progress("Await published graphics preset " + expected)
                    page.wait_for_function("tier => document.querySelector('#watch-status').dataset.graphicsQuality === tier", arg=expected)
                    status = published_status()
                    current = status.get("graphicsQuality", "")
                    check(status.get("paused") == "true", "Changing the graphics preset through G retains pause", selected_quality=current)
                    expected_sun_shadows = expected != "minimum"
                    check(status.get("sunShadowsEnabled") == str(expected_sun_shadows).lower(),
                          "Ordinary G selection applies the declared actual sun-shadow setting: " + expected,
                          stage=name, selected_quality=current, expected_sun_shadows_enabled=expected_sun_shadows,
                          observed_sun_shadows_enabled=status.get("sunShadowsEnabled"))
                check(current == args.quality and status.get("paused") == "true",
                      "The ordinary graphics controls select the requested tier while paused", requested_quality=args.quality, selected_quality=current)
                if presses:
                    after = export_snapshot(name + "-after-graphics")
                    check(after["state"] == before["state"], "Graphics selection preserves the entire exported expedition")
                report["quality_selections"].append({"stage": name, "initial_quality": initial_quality,
                                                     "initial_sun_shadows_enabled": initial_sun_shadows,
                                                     "selected_quality": current,
                                                     "sun_shadows_enabled": status.get("sunShadowsEnabled") == "true",
                                                     "g_key_presses": presses, "paused": True})

            def launch() -> None:
                progress("Click Begin on the ordinary launch page")
                page.locator("#begin").click()
                progress("Await the exported game ready signal")
                page.wait_for_function("document.body.dataset.game === 'ready'")
                progress("Await the first accessible game status")
                page.wait_for_function("document.querySelector('#watch-status').dataset.minute !== undefined")

            def screenshot(name: str) -> bytes:
                progress("Capture actual browser pixels: " + name)
                return page.screenshot(path=str(output / name))

            def check_rendered_edges(name: str) -> None:
                # Inspect the captured PNG, not the WebGL drawing buffer,
                # which the browser may discard after presenting each frame.
                # The authored daylight opening has visible landscape at these
                # positions; stale engine resize margins leave them black even
                # when the DOM canvas and its backing size are both correct.
                pixels = page.evaluate("""async encoded => {
                    const bytes = Uint8Array.from(atob(encoded), value => value.charCodeAt(0));
                    const bitmap = await createImageBitmap(new Blob([bytes], {type: 'image/png'}));
                    const surface = new OffscreenCanvas(bitmap.width, bitmap.height);
                    const drawing = surface.getContext('2d', {willReadFrequently: true});
                    if (!drawing) throw new Error('Unable to inspect the captured browser screenshot.');
                    drawing.drawImage(bitmap, 0, 0);
                    const samples = [0.25, 0.5, 0.75].flatMap(fraction => {
                        const y = Math.floor(bitmap.height * fraction);
                        return [8, bitmap.width - 9].map(x => ({x, y,
                            rgba: Array.from(drawing.getImageData(x, y, 1, 1).data)}));
                    });
                    const result = {size: [bitmap.width, bitmap.height], samples};
                    bitmap.close();
                    return result;
                }""", base64.b64encode(screenshot(name)).decode("ascii"))
                check(all(max(sample["rgba"][:3]) > 3 for sample in pixels["samples"]),
                      "The rendered daylight world reaches both browser edges after resize: " + name,
                      screenshot=name, image_size=pixels["size"], samples=pixels["samples"])

            def check_play_surface(controls_visible: bool, stage: str) -> None:
                layout = page.evaluate("""() => {
                    const canvas = document.getElementById('canvas').getBoundingClientRect();
                    return {x: canvas.x, y: canvas.y, width: canvas.width, height: canvas.height,
                        viewport: [innerWidth, innerHeight],
                        toolbar: getComputedStyle(document.querySelector('.watch-bar')).display !== 'none',
                        footer: getComputedStyle(document.querySelector('.watch-footer')).display !== 'none'};
                }""")
                check(abs(layout["x"]) <= 1 and abs(layout["y"]) <= 1
                      and abs(layout["width"] - layout["viewport"][0]) <= 1
                      and abs(layout["height"] - layout["viewport"][1]) <= 1,
                      "The game canvas fills the browser viewport during " + stage, layout=layout)
                check(layout["toolbar"] == controls_visible and layout["footer"] == controls_visible,
                      "Browser session controls match the active interface: " + stage,
                      expected_controls_visible=controls_visible, layout=layout)

            launch()
            opening_status = summary()
            check(opening_status.get("alive") == "true" and opening_status.get("mode") == build_info["runtime_mode"],
                  "Exported game reaches the declared live real-time expedition through the launch page")
            progress("Observe WebGL renderer and actual canvas dimensions")
            report["graphics"] = page.locator("#canvas").evaluate("""canvas => {
                const gl = canvas.getContext('webgl2');
                if (!gl) return {webgl2: false};
                const extension = gl.getExtension('WEBGL_debug_renderer_info');
                return {webgl2: true, vendor: gl.getParameter(gl.VENDOR), renderer: gl.getParameter(gl.RENDERER),
                    backing_pixels: [canvas.width, canvas.height], css_pixels: [canvas.clientWidth, canvas.clientHeight],
                    device_pixel_ratio: window.devicePixelRatio,
                    device: extension ? gl.getParameter(extension.UNMASKED_RENDERER_WEBGL) : 'unavailable'};
            }""")
            pause()
            check_play_surface(True, "paused desktop play")
            initial = export_snapshot("01-opening")
            select_quality("01-opening", initial)
            for viewport in ({"width": 1024, "height": 720}, report["viewport"]):
                progress("Resize the paused browser to %d × %d" % (viewport["width"], viewport["height"]))
                page.set_viewport_size(viewport)
                page.wait_for_function("document.getElementById('canvas').clientWidth === innerWidth && document.getElementById('canvas').clientHeight === innerHeight")
                published_status()
                check_play_surface(True, "%d × %d paused layout" % (viewport["width"], viewport["height"]))
                check_rendered_edges("01-resized-%dx%d.png" % (viewport["width"], viewport["height"]))
            screenshot("01-opening.png")
            check(initial["state"]["exploration"]["x_mm"] == -4000 and initial["state"]["exploration"]["z_mm"] == 6000,
                  "Startup preserves the authored opening position")

            # Direct continuous movement, followed by a full-state pause check.
            resume()
            check_play_surface(False, "active exploration")
            progress("Hold ordinary S input for one second")
            page.keyboard.down("s")
            page.wait_for_timeout(1000)
            page.keyboard.up("s")
            screenshot("02-active-exploration.png")
            pause()
            walked = export_snapshot("02-walked")
            a, b = initial["state"]["exploration"], walked["state"]["exploration"]
            distance = math.hypot(b["x_mm"] - a["x_mm"], b["z_mm"] - a["z_mm"])
            check(distance >= 350 and state_ticks(walked["state"]) > state_ticks(initial["state"]),
                  "Real keyboard input moves the player while simulation time advances", distance_mm=distance)
            progress("Observe complete-state manual pause for 1.2 seconds")
            page.wait_for_timeout(1200)
            stopped = export_snapshot("03-paused")
            check(stopped["state"] == walked["state"], "Manual pause preserves the complete exported snapshot")

            # The actual map and toolbar focus boundary exercise scene input.
            resume()
            progress("Open the field map with M")
            page.keyboard.press("m")
            wait_paused()
            published_status()
            check_play_surface(False, "paused field map")
            screenshot("04-map.png")
            mapped = export_snapshot("04-map")
            progress("Read the paused map for 700 ms")
            page.wait_for_timeout(700)
            mapped_later = export_snapshot("05-map-still")
            check(mapped_later["state"] == mapped["state"], "Reading the field map stops complete-state progression")
            map_status = published_status()
            check(map_status.get("paused") == "true" and map_status.get("pauseKind") == "map",
                  "Exporting through browser controls preserves the paused field map")
            focus_canvas()
            progress("Close the field map with M")
            page.keyboard.press("m")
            wait_paused(False)
            progress("Hold S before transferring keyboard focus")
            page.keyboard.down("s")
            page.wait_for_timeout(250)
            progress("Transfer focus to the real toolbar with Shift+Tab and release S")
            page.keyboard.press("Shift+Tab")
            page.keyboard.up("s")
            wait_paused()
            focus_state = export_snapshot("06-toolbar-focus")
            focus_canvas()
            progress("Observe returned canvas focus without explicit resume for one second")
            page.wait_for_timeout(1000)
            check(summary().get("paused") == "true", "Returning canvas focus does not implicitly resume")
            focus_later = export_snapshot("07-refocused")
            check(focus_later["state"] == focus_state["state"], "Toolbar focus loss retains zero unattended progression")
            resume()
            progress("Observe ordinary resumed frames with no held input for one second")
            page.wait_for_timeout(1000)
            pause()
            released = export_snapshot("07b-resumed-focus")
            before_focus = focus_state["state"]["exploration"]
            after_focus = released["state"]["exploration"]
            check((after_focus["x_mm"], after_focus["z_mm"]) == (before_focus["x_mm"], before_focus["z_mm"])
                  and state_ticks(released["state"]) > state_ticks(focus_state["state"]),
                  "Explicit resume advances time without replaying movement held before focus loss")

            # A real main-thread stall must pause, with no accumulated time debt.
            resume()
            progress("Induce a 750 ms browser main-thread stall")
            page.evaluate("() => { const end = performance.now() + 750; while (performance.now() < end) {} }")
            wait_paused()
            stalled = export_snapshot("08-stalled")
            progress("Observe stability after the induced stall for 800 ms")
            page.wait_for_timeout(800)
            stalled_later = export_snapshot("09-stall-paused")
            check(stalled_later["state"] == stalled["state"], "An induced 750 ms browser stall pauses and remains stable")

            # Use a real in-progress drink; its starting water must be spent once.
            import_file("01-opening")
            restored = export_snapshot("10-imported-opening")
            check(restored["state"] == initial["state"], "Portable import restores the entire exported expedition")
            resume()
            progress("Start a real drink with 1 and allow 500 ms of ordinary frames")
            page.keyboard.press("1")
            page.wait_for_timeout(500)
            pause()
            working = export_snapshot("11-midtask")
            job = working["state"]["exploration"]["job"]
            check(job.get("kind") == "drink" and 0 < job.get("elapsed_ticks", 0) < job.get("duration_ticks", 0),
                  "A real inventory action produces an exportable partially completed task", job=job)
            water = initial["state"]["player"]["inventory"]["water"]
            check(working["state"]["player"]["inventory"]["water"] == water - 1,
                  "Starting the task spends exactly one carried water")
            progress("Save the partial task through the ordinary browser toolbar")
            page.locator('[data-action="save"]').click()
            progress("Await the virtual-filesystem save response")
            page.locator("#toast").filter(has_text="Watch saved.").wait_for(state="visible")
            wait_persisted(working["sha256"])
            check(True, "The exact midtask save reaches persistent browser storage before reload")
            progress("Reload the real browser page after confirmed persistence")
            page.reload(wait_until="networkidle")
            launch()
            pause()
            reloaded_opening = export_snapshot("12-reloaded-opening")
            select_quality("12-reloaded-opening", reloaded_opening)
            progress("Load the saved partial task through the browser toolbar")
            page.locator('[data-action="load"]').click()
            progress("Await the saved-watch restore response")
            page.locator("#toast").filter(has_text="Watch restored.").wait_for(state="visible")
            reloaded = export_snapshot("12-reloaded-midtask")
            check(reloaded["state"] == working["state"], "Browser save survives page reload and restores exact midtask state")
            resume()
            progress("Allow 4.3 seconds of ordinary frames to complete restored work")
            page.wait_for_timeout(4300)
            pause()
            completed = export_snapshot("13-completed")
            check(completed["state"]["exploration"]["job"] == {}, "Restored real-time work completes through ordinary frames")
            check(completed["state"]["player"]["inventory"]["water"] == water - 1,
                  "Restored work does not spend starting supplies a second time")

            malformed = output / "invalid-import.json"
            malformed.write_text('{"schema": 999, "state": {}}', encoding="utf-8")
            progress("Select the malformed portable import")
            page.locator("#watch-file").set_input_files(str(malformed))
            progress("Await the explicit malformed-import rejection")
            page.locator("#toast").filter(has_text="Save envelope fields do not match a supported version.").wait_for(state="visible")
            rejected = export_snapshot("14-after-invalid-import")
            check(rejected["state"] == completed["state"], "A rejected portable import preserves the live expedition")
            screenshot("15-final.png")
            script_errors = [entry["text"] for entry in report["console"] if entry["kind"] == "error" and re.search(r"SCRIPT ERROR|Parse Error|Compile Error|ERROR:|Uncaught", entry["text"], re.I)]
            check(not report["page_errors"] and not script_errors, "The exercised browser session has no JavaScript or Godot runtime errors", runtime_errors=script_errors)
            progress("Close the completed isolated browser context")
            context.close()
            context = None
            report["status"] = "passed"
        return 0
    except Exception as error:
        report["error"] = f"{type(error).__name__}: {error}"
        report["failed_condition"] = report["pending_condition"]
        print("BROWSER VALIDATION FAILED: " + report["error"], file=sys.stderr, flush=True)
        print("BROWSER FAILED CONDITION: " + report["failed_condition"], file=sys.stderr, flush=True)
        return 1
    finally:
        if context:
            try:
                context.close()
            except Exception:
                pass
        if server:
            server.shutdown()
            server.server_close()
        if previous_tempdir is None:
            os.environ.pop("TMPDIR", None)
        else:
            os.environ["TMPDIR"] = previous_tempdir
        report["elapsed_seconds"] = round(time.monotonic() - started, 3)
        report["passed_checks"] = sum(bool(item["passed"]) for item in report["checks"])
        (output / "browser-validation.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    raise SystemExit(main())
