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
import subprocess
import sys
import threading
import time

from bootstrap import ROOT, isolated_environment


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
    parser.add_argument("--timeout", type=int, default=180)
    args = parser.parse_args()
    if args.timeout <= 0:
        parser.error("--timeout must be a positive number of seconds")
    output = args.output.resolve()
    folder = args.directory.resolve()
    output.mkdir(parents=True, exist_ok=True)
    report: dict = {
        "status": "failed", "checks": [], "console": [], "page_errors": [],
        "started_at": datetime.now(timezone.utc).isoformat(),
        "viewport": {"width": 1280, "height": 800},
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
        report["revision"] = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
        report["source_dirty"] = bool(subprocess.check_output(["git", "status", "--porcelain"], cwd=ROOT, text=True).strip())
        report["build_hashes"] = {name: sha256(folder / name) for name in ("index.pck", "index.wasm", "site.js", "index.html")}
        server = ThreadingHTTPServer(("127.0.0.1", 0), partial(QuietHandler, directory=str(folder)))
        thread = threading.Thread(target=server.serve_forever, daemon=True)
        thread.start()
        url = f"http://127.0.0.1:{server.server_port}/"

        def check(ok: bool, description: str, **evidence: object) -> None:
            report["checks"].append({"description": description, "passed": bool(ok), **evidence})
            print(("PASS: " if ok else "FAIL: ") + description, flush=True)
            if not ok:
                if page:
                    try:
                        page.screenshot(path=str(output / "failure.png"), timeout=15000)
                    except Exception:
                        pass
                raise BrowserFailure(description)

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
        with sync_playwright() as playwright:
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
            page.set_default_timeout(args.timeout * 1000)
            page.on("console", lambda message: report["console"].append({"kind": message.type, "text": message.text}))
            page.on("pageerror", lambda error: report["page_errors"].append(str(error)))
            page.goto(url, wait_until="networkidle")

            def summary() -> dict:
                return page.locator("#watch-status").evaluate("node => ({...node.dataset})")

            def wait_paused(value: bool = True) -> None:
                page.wait_for_function("value => document.querySelector('#watch-status').dataset.paused === String(value)", arg=value)

            def focus_canvas() -> None:
                # The centre of the canvas can contain Resume or a chart point.
                # This corner is outside every in-game instrument/modal at this
                # fixed viewport, so returning focus cannot activate game UI.
                page.locator("#canvas").click(position={"x": 8, "y": 8})
                page.wait_for_function("document.hasFocus() && document.activeElement === document.getElementById('canvas')")

            def published_status() -> dict:
                # The bridge publishes every 250 ms. A cached data-paused value
                # can predate a blur or input, so wait for its next actual write
                # instead of guessing a delay or toggling an already changed UI.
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
                    page.keyboard.press("Escape")
                wait_paused()

            def resume() -> None:
                focus_canvas()
                if published_status().get("paused") == "true":
                    page.keyboard.press("Escape")
                wait_paused(False)

            def export_snapshot(name: str) -> dict:
                with page.expect_download() as download_info:
                    page.locator('[data-action="export"]').click()
                path = output / (name + ".json")
                download_info.value.save_as(path)
                data = json.loads(path.read_text(encoding="utf-8"))
                if "state" not in data:
                    raise BrowserFailure("Portable export did not contain a complete state envelope.")
                return data

            def import_file(name: str) -> None:
                page.locator("#watch-file").set_input_files(str(output / (name + ".json")))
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
                    page.wait_for_function(predicate, arg=digest, polling=100, timeout=args.timeout * 1000)
                except PlaywrightTimeoutError as error:
                    raise BrowserFailure(f"The exact midtask save did not reach /userfs FILE_DATA within {args.timeout} seconds; reload was withheld.") from error
                report["persistent_save"] = {"database": "/userfs", "store": "FILE_DATA",
                                             "file": "rill-expedition.json", "sha256": digest, "confirmed": True}

            def state_ticks(state: dict) -> int:
                return state["minute"] * 40 + state["exploration"]["tick"]

            def launch() -> None:
                page.locator("#begin").click()
                page.wait_for_function("document.body.dataset.game === 'ready'")
                page.wait_for_function("document.querySelector('#watch-status').dataset.minute !== undefined")

            launch()
            check(summary().get("alive") == "true", "Exported game reaches a live expedition through the launch page")
            report["graphics"] = page.locator("#canvas").evaluate("""canvas => {
                const gl = canvas.getContext('webgl2');
                if (!gl) return {webgl2: false};
                const extension = gl.getExtension('WEBGL_debug_renderer_info');
                return {webgl2: true, vendor: gl.getParameter(gl.VENDOR), renderer: gl.getParameter(gl.RENDERER),
                    device: extension ? gl.getParameter(extension.UNMASKED_RENDERER_WEBGL) : 'unavailable'};
            }""")
            pause()
            initial = export_snapshot("01-opening")
            page.screenshot(path=str(output / "01-opening.png"))
            check(initial["state"]["exploration"]["x_mm"] == -4000 and initial["state"]["exploration"]["z_mm"] == 6000,
                  "Startup preserves the authored opening position")

            # Direct continuous movement, followed by a full-state pause check.
            resume()
            page.keyboard.down("s")
            page.wait_for_timeout(1000)
            page.keyboard.up("s")
            pause()
            walked = export_snapshot("02-walked")
            a, b = initial["state"]["exploration"], walked["state"]["exploration"]
            distance = math.hypot(b["x_mm"] - a["x_mm"], b["z_mm"] - a["z_mm"])
            check(distance >= 350 and state_ticks(walked["state"]) > state_ticks(initial["state"]),
                  "Real keyboard input moves the player while simulation time advances", distance_mm=distance)
            page.wait_for_timeout(1200)
            stopped = export_snapshot("03-paused")
            check(stopped["state"] == walked["state"], "Manual pause preserves the complete exported snapshot")

            # The actual map and toolbar focus boundary exercise scene input.
            resume()
            page.keyboard.press("m")
            wait_paused()
            page.screenshot(path=str(output / "04-map.png"))
            mapped = export_snapshot("04-map")
            page.wait_for_timeout(700)
            mapped_later = export_snapshot("05-map-still")
            check(mapped_later["state"] == mapped["state"], "Reading the field map stops complete-state progression")
            focus_canvas()
            page.keyboard.press("m")
            wait_paused(False)
            page.keyboard.down("s")
            page.wait_for_timeout(250)
            page.keyboard.press("Shift+Tab")
            page.keyboard.up("s")
            wait_paused()
            focus_state = export_snapshot("06-toolbar-focus")
            focus_canvas()
            page.wait_for_timeout(1000)
            check(summary().get("paused") == "true", "Returning canvas focus does not implicitly resume")
            focus_later = export_snapshot("07-refocused")
            check(focus_later["state"] == focus_state["state"], "Toolbar focus loss retains zero unattended progression")
            resume()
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
            page.evaluate("() => { const end = performance.now() + 750; while (performance.now() < end) {} }")
            wait_paused()
            stalled = export_snapshot("08-stalled")
            page.wait_for_timeout(800)
            stalled_later = export_snapshot("09-stall-paused")
            check(stalled_later["state"] == stalled["state"], "An induced 750 ms browser stall pauses and remains stable")

            # Use a real in-progress drink; its starting water must be spent once.
            import_file("01-opening")
            restored = export_snapshot("10-imported-opening")
            check(restored["state"] == initial["state"], "Portable import restores the entire exported expedition")
            resume()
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
            page.locator('[data-action="save"]').click()
            page.locator("#toast").filter(has_text="Watch saved.").wait_for(state="visible")
            wait_persisted(working["sha256"])
            check(True, "The exact midtask save reaches persistent browser storage before reload")
            page.reload(wait_until="networkidle")
            launch()
            pause()
            page.locator('[data-action="load"]').click()
            page.locator("#toast").filter(has_text="Watch restored.").wait_for(state="visible")
            reloaded = export_snapshot("12-reloaded-midtask")
            check(reloaded["state"] == working["state"], "Browser save survives page reload and restores exact midtask state")
            resume()
            page.wait_for_timeout(4300)
            pause()
            completed = export_snapshot("13-completed")
            check(completed["state"]["exploration"]["job"] == {}, "Restored real-time work completes through ordinary frames")
            check(completed["state"]["player"]["inventory"]["water"] == water - 1,
                  "Restored work does not spend starting supplies a second time")

            malformed = output / "invalid-import.json"
            malformed.write_text('{"schema": 999, "state": {}}', encoding="utf-8")
            page.locator("#watch-file").set_input_files(str(malformed))
            page.locator("#toast").filter(has_text="Save envelope fields do not match a supported version.").wait_for(state="visible")
            rejected = export_snapshot("14-after-invalid-import")
            check(rejected["state"] == completed["state"], "A rejected portable import preserves the live expedition")
            page.screenshot(path=str(output / "15-final.png"))
            script_errors = [entry["text"] for entry in report["console"] if entry["kind"] == "error" and re.search(r"SCRIPT ERROR|Parse Error|Compile Error|ERROR:|Uncaught", entry["text"], re.I)]
            check(not report["page_errors"] and not script_errors, "The exercised browser session has no JavaScript or Godot runtime errors", runtime_errors=script_errors)
            report["status"] = "passed"
            context.close()
            context = None
        return 0
    except Exception as error:
        report["error"] = f"{type(error).__name__}: {error}"
        print("BROWSER VALIDATION FAILED: " + report["error"], file=sys.stderr, flush=True)
        if page:
            try:
                page.screenshot(path=str(output / "failure.png"), timeout=15000)
            except Exception:
                pass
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
