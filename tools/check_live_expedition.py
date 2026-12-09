#!/usr/bin/env python3
"""Smoke-check the published Pages origin in a fresh software-WebGL browser.

This separate delivery check does not replace browser acceptance or publish a
build. It uses ordinary input and the existing read-only status; no saves,
imports, runtime overrides, automatic resume retries or user profile are used.
"""
from __future__ import annotations

import argparse
import base64
from contextlib import ExitStack
from datetime import datetime, timezone
import hashlib
from importlib.metadata import version
import json
import os
from pathlib import Path
import platform
import re
import tempfile
import time
from urllib.request import HTTPRedirectHandler, Request, build_opener

from bootstrap import ROOT, isolated_environment
from export_web import source_identity

BASE_URL = "https://dovvnloading.github.io/Endless-Survival/"
PLAYWRIGHT_VERSION = "1.62.0"
TIMEOUT_MS = 180_000
VIEWPORT = {"width": 1280, "height": 800}


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, request, response, code, message, headers, new_url):
        raise RuntimeError(f"Unexpected redirect from the fixed public asset: {new_url}")


def hex_digest(value: str, length: int) -> str:
    if re.fullmatch(r"[0-9a-f]{%d}" % length, value) is None:
        raise argparse.ArgumentTypeError(f"Expected exactly {length} lowercase hexadecimal characters")
    return value


def download(name: str, limit: int, retain: bool = False) -> tuple[bytes, dict]:
    """Bound bytes/time and reject redirects away from the exact public asset."""
    url = BASE_URL + name
    started = time.monotonic()
    digest, size, chunks = hashlib.sha256(), 0, []
    request = Request(url, headers={"Cache-Control": "no-cache", "User-Agent": "Endless-Survival-live-check"})
    with build_opener(NoRedirect).open(request, timeout=60) as response:
        if response.status != 200 or response.geturl() != url:
            raise RuntimeError(f"Unexpected public asset response: {response.status} {response.geturl()}")
        while block := response.read(1024 * 1024):
            size += len(block)
            if size > limit or time.monotonic() - started > 60:
                raise RuntimeError(f"Public download exceeded its byte/time bound: {name}")
            digest.update(block)
            if retain:
                chunks.append(block)
    return b"".join(chunks), {"url": url, "status": 200, "bytes": size, "sha256": digest.hexdigest()}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--accepted-revision", required=True, type=lambda value: hex_digest(value, 40))
    parser.add_argument("--expected-source-sha256", required=True, type=lambda value: hex_digest(value, 64))
    parser.add_argument("--output", type=Path, default=ROOT / "reports/local/live-browser")
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    report_path = output / "live-browser.json"
    if report_path.exists():
        parser.error("The output already contains a live check; use a new --output directory")
    report = {"status": "failed", "base_url": BASE_URL, "checks": [], "progress": [],
              "page_errors": [], "console_errors": [], "runtime_errors": [], "error_count": 0, "runtime_error_count": 0,
              "started_at": datetime.now(timezone.utc).isoformat(),
              "expected_public": {"source_revision": args.accepted_revision,
                                  "source_sha256": args.expected_source_sha256},
              "scope": "Published-origin delivery smoke in isolated Chromium/SwiftShader; not human or target-GPU acceptance."}
    started = time.monotonic()
    page = None
    previous_tempdir = os.environ.get("TMPDIR")

    def progress(condition: str) -> None:
        report["pending_condition"] = condition
        report["progress"].append({"condition": condition, "elapsed_seconds": round(time.monotonic() - started, 3)})
        print("LIVE: " + condition, flush=True)

    def check(ok: bool, description: str, **evidence) -> None:
        report["checks"].append({"description": description, "passed": bool(ok), **evidence})
        if not ok:
            raise RuntimeError(description)
        print("PASS: " + description, flush=True)

    def error(kind: str, text: str) -> None:
        report["error_count"] += 1
        if len(report[kind]) < 50:
            report[kind].append(text[:4000])
        if kind == "page_errors" or re.search(r"SCRIPT ERROR|Parse Error|Compile Error|ERROR:|Uncaught", text, re.I):
            report["runtime_error_count"] += 1
            if len(report["runtime_errors"]) < 50:
                report["runtime_errors"].append(text[:4000])

    def capture_failure() -> None:
        if report["status"] == "passed" or page is None or page.is_closed():
            return
        try:
            page.screenshot(path=str(output / "failure.png"), timeout=30_000)
        except Exception as failure:
            report["failure_screenshot_error"] = str(failure)
        try:
            status = page.locator("#watch-status")
            report["failure_observation"] = {"url": page.url,
                "active_element": page.locator(":focus").get_attribute("id", timeout=2000),
                "status": {key: status.get_attribute("data-" + key, timeout=2000)
                           for key in ("paused", "pause-kind", "minute", "position", "graphics-quality", "sun-shadows-enabled")},
                "launch_error": page.locator("#failure-reason").inner_text(timeout=2000)}
        except Exception as failure:
            report["failure_observation_error"] = str(failure)

    try:
        progress("Verify exact public manifest and downloaded resource pack")
        report["checker_checkout"] = source_identity()
        check(report["checker_checkout"]["source_sha256"] == args.expected_source_sha256,
              "The checker checkout retains the expected runtime inputs; its commit is recorded separately")
        raw, report["manifest_download"] = download("build-info.json", 16_384, retain=True)
        (output / "public-build-info.json").write_bytes(raw)
        build = json.loads(raw)
        report["public_build"] = build
        check(isinstance(build, dict) and set(build) == {"format_version", "runtime_mode", "source_revision", "dirty", "source_sha256", "payload"}
              and type(build["format_version"]) is int and build["format_version"] == 1 and build["runtime_mode"] == "exploration"
              and build["dirty"] is False and build["source_revision"] == args.accepted_revision
              and build["source_sha256"] == args.expected_source_sha256,
              "The public manifest identifies the exact accepted clean real-time revision")
        payload = build["payload"]
        check(isinstance(payload, dict) and set(payload) == {"path", "bytes", "sha256"}
              and isinstance(payload["sha256"], str) and re.fullmatch(r"[0-9a-f]{64}", payload["sha256"]) is not None
              and payload["path"] == f"game-{payload['sha256'][:12]}.pck"
              and type(payload["bytes"]) is int and 0 < payload["bytes"] <= 64 * 1024 * 1024,
              "The manifest binds a bounded content-addressed resource pack")
        _, report["payload_download"] = download(payload["path"], payload["bytes"])
        check(report["payload_download"]["bytes"] == payload["bytes"]
              and report["payload_download"]["sha256"] == payload["sha256"],
              "Downloaded public pack bytes match the manifest")

        from playwright.sync_api import sync_playwright
        check(version("playwright") == PLAYWRIGHT_VERSION, "The browser runner uses the pinned Playwright version")
        temporary = ROOT / "build/t"
        temporary.mkdir(parents=True, exist_ok=True)
        if len(os.fsencode(temporary / "org.chromium.Chromium.XXXXXX/SingletonSocket")) >= 108:
            raise RuntimeError("Checkout path is too long for Chromium's temporary socket")
        os.environ["TMPDIR"] = str(temporary)
        environment = isolated_environment()
        environment["TMPDIR"] = str(temporary)
        with tempfile.TemporaryDirectory(prefix="live-", dir=temporary) as profile, sync_playwright() as playwright, ExitStack() as diagnostics:
            progress("Open the real public URL in a fresh isolated Chromium profile")
            context = playwright.chromium.launch_persistent_context(
                profile, headless=True, viewport=VIEWPORT, device_scale_factor=1, env=environment,
                args=["--no-sandbox", "--disable-dev-shm-usage", "--disable-background-networking",
                      "--disable-breakpad", "--disable-crash-reporter", "--use-gl=angle",
                      "--use-angle=swiftshader", "--enable-unsafe-swiftshader"],
            )
            page = context.pages[0]
            diagnostics.callback(capture_failure)
            page.set_default_timeout(TIMEOUT_MS)
            page.on("pageerror", lambda exception: error("page_errors", str(exception)))
            page.on("console", lambda message: error("console_errors", message.text) if message.type == "error" else None)
            # Inspector payload limits belong to their DevTools session. Observe
            # and read the exact PCK through this same bounded session, installed
            # before navigation; Playwright's separate Response.body cache may
            # evict this 19.5 MB binary before the game has finished loading.
            collector = context.new_cdp_session(page)
            pack_url = BASE_URL + payload["path"]
            observed = {"request_count": 0, "response_count": 0, "redirected": False,
                        "max_total_buffer_bytes": 64 * 1024 * 1024, "max_resource_buffer_bytes": 32 * 1024 * 1024}
            report["browser_payload_collection"] = observed

            def requested(event: dict) -> None:
                url = event["request"]["url"]
                if url == pack_url:
                    observed["request_count"] += 1
                    if observed["request_count"] == 1:
                        observed["request_id"] = event["requestId"]
                if event.get("redirectResponse") and (url == pack_url or event["redirectResponse"]["url"] == pack_url):
                    observed["redirected"] = True

            def responded(event: dict) -> None:
                response = event["response"]
                if response["url"] == pack_url:
                    observed["response_count"] += 1
                    observed.update(response_id=event["requestId"], url=response["url"], status=response["status"])

            def completed(event: dict) -> None:
                if event["requestId"] == observed.get("request_id"):
                    observed["loading_finished"] = True

            def failed(event: dict) -> None:
                if event["requestId"] == observed.get("request_id"):
                    observed["loading_error"] = event.get("errorText", "Network loading failed")

            collector.on("Network.requestWillBeSent", requested)
            collector.on("Network.responseReceived", responded)
            collector.on("Network.loadingFinished", completed)
            collector.on("Network.loadingFailed", failed)
            collector.send("Network.enable", {"maxTotalBufferSize": observed["max_total_buffer_bytes"],
                                               "maxResourceBufferSize": observed["max_resource_buffer_bytes"]})
            report["runner"] = {"os": platform.platform(), "processor": platform.processor(), "logical_processors": os.cpu_count(),
                                "playwright": version("playwright"), "browser": context.browser.version if context.browser else "Chromium persistent context",
                                "executable": playwright.chromium.executable_path, "viewport": VIEWPORT, "isolated_profile": True}
            response = page.goto(BASE_URL, wait_until="networkidle")
            check(response is not None and response.status == 200 and page.url == BASE_URL and response.request.redirected_from is None,
                  "The browser opened the fixed public Pages origin without redirect")
            report["runner"]["user_agent"] = page.evaluate("navigator.userAgent")
            check(page.locator('meta[name="game-revision"]').get_attribute("content") == args.accepted_revision
                  and page.locator('meta[name="game-source-dirty"]').get_attribute("content") == "false"
                  and page.evaluate("GODOT_CONFIG.mainPack") == payload["path"]
                  and page.evaluate("GODOT_CONFIG.fileSizes[GODOT_CONFIG.mainPack]") == payload["bytes"],
                  "The actual public shell selects the accepted revision and pack")
            progress("Click the ordinary Begin button and verify the browser's actual pack response")
            page.locator("#begin").click()
            deadline = time.monotonic() + TIMEOUT_MS / 1000
            while not observed.get("loading_finished"):
                if observed.get("loading_error"):
                    raise RuntimeError(observed["loading_error"])
                if time.monotonic() >= deadline:
                    raise RuntimeError("The exact public PCK did not finish loading within the bounded wait")
                page.wait_for_timeout(50)  # Dispatch CDP events; never repeat a request or input.
            check(observed["request_count"] == 1 and observed["response_count"] == 1
                  and observed.get("request_id") == observed.get("response_id") and observed.get("status") == 200
                  and observed.get("url") == pack_url and not observed["redirected"] and not observed.get("loading_error"),
                  "The bounded inspector session observed one completed exact public PCK request without redirect")
            encoded = collector.send("Network.getResponseBody", {"requestId": observed["request_id"]})
            check(encoded.get("base64Encoded") is True and isinstance(encoded.get("body"), str)
                  and len(encoded["body"]) == 4 * ((payload["bytes"] + 2) // 3),
                  "The same inspector session returned the complete bounded binary PCK body")
            body = base64.b64decode(encoded["body"], validate=True)
            report["browser_payload"] = {"url": observed["url"], "status": observed["status"], "request_id": observed["request_id"],
                                         "bytes": len(body), "sha256": hashlib.sha256(body).hexdigest(), "collector": "same bounded CDP session"}
            check(len(body) == payload["bytes"]
                  and report["browser_payload"]["sha256"] == payload["sha256"],
                  "The pack actually received by Chromium matches the hash-verified public pack")
            del body, encoded
            collector.detach()
            page.wait_for_function("document.body.dataset.game === 'ready' && document.querySelector('#watch-status').dataset.minute !== undefined")

            def fresh_status() -> dict:
                return page.locator("#watch-status").evaluate("""(node, timeout) => new Promise((resolve, reject) => {
                    const observer = new MutationObserver(() => { observer.disconnect(); clearTimeout(timer); resolve({...node.dataset}); });
                    const timer = setTimeout(() => { observer.disconnect(); reject(new Error('No fresh game status')); }, timeout);
                    observer.observe(node, {attributes: true, attributeFilter: ['data-paused']});
                })""", TIMEOUT_MS)

            def wait_pause(paused: bool, kind: str = "") -> dict:
                page.wait_for_function("value => document.querySelector('#watch-status').dataset.paused === value", arg=str(paused).lower())
                status = fresh_status()
                check(status.get("paused") == str(paused).lower() and (not kind or status.get("pauseKind") == kind),
                      "The requested pause state remains observed", expected_paused=paused, expected_kind=kind, status=status)
                return status

            def check_layout(stage: str) -> None:
                layout = page.evaluate("""() => { const r = document.getElementById('canvas').getBoundingClientRect();
                    return {x: r.x, y: r.y, width: r.width, height: r.height,
                        toolbar: getComputedStyle(document.querySelector('.watch-bar')).display !== 'none',
                        footer: getComputedStyle(document.querySelector('.watch-footer')).display !== 'none'}; }""")
                check(abs(layout["x"]) <= 1 and abs(layout["y"]) <= 1 and abs(layout["width"] - 1280) <= 1
                      and abs(layout["height"] - 800) <= 1 and not layout["toolbar"] and not layout["footer"],
                      "The canvas fills the viewport and HTML controls stay hidden during " + stage, layout=layout)

            def walk(key: str, before: dict) -> dict:
                progress("Hold ordinary " + key.upper() + " until published time and position advance")
                page.keyboard.down(key)
                try:
                    after = page.locator("#watch-status").evaluate("""(node, before) => new Promise((resolve, reject) => {
                        const origin = before.position.split(',').map(Number);
                        const finish = (value, failure) => { observer.disconnect(); clearTimeout(timer); failure ? reject(new Error(value)) : resolve(value); };
                        const inspect = () => { const current = {...node.dataset};
                            if (current.paused !== 'false') { finish('Unexpected pause during held movement', true); return; }
                            const position = current.position.split(',').map(Number);
                            if (Number(current.minute) > Number(before.minute) && Math.hypot(position[0] - origin[0], position[1] - origin[1]) >= 350)
                                finish(current, false);
                        };
                        const observer = new MutationObserver(inspect);
                        const timer = setTimeout(() => finish('Held movement did not advance both time and position within 20 seconds', true), 20000);
                        observer.observe(node, {attributes: true, attributeFilter: ['data-paused', 'data-minute', 'data-position']});
                        inspect();
                    })""", before)
                finally:
                    page.keyboard.up(key)
                check(True, "Ordinary held input advances live time and position", key=key, before=before, after=after)
                return after

            progress("Focus the canvas and select the public Minimum preset through ordinary G input")
            page.locator("#canvas").click(position={"x": 8, "y": 400})
            page.wait_for_function("document.hasFocus() && document.activeElement === document.getElementById('canvas')")
            initial = fresh_status()
            check(initial.get("mode") == "exploration" and initial.get("alive") == "true", "The public launch reaches the real-time expedition")
            if initial.get("paused") != "true":
                page.keyboard.press("Escape")
            status = wait_pause(True)
            check(status.get("graphicsQuality") == "quality" and status.get("sunShadowsEnabled") == "true", "The fresh session starts with Quality and actual sun shadows")
            for tier in ("balanced", "performance", "minimum"):
                page.keyboard.press("g")
                page.wait_for_function("tier => document.querySelector('#watch-status').dataset.graphicsQuality === tier", arg=tier)
                status = fresh_status()
                check(status.get("paused") == "true" and status.get("graphicsQuality") == tier
                      and status.get("sunShadowsEnabled") == str(tier != "minimum").lower(),
                      "Ordinary G applies the actual paused graphics selection", tier=tier, status=status)
            report["graphics"] = page.locator("#canvas").evaluate("""canvas => { const gl = canvas.getContext('webgl2');
                if (!gl) return {webgl2: false}; const extension = gl.getExtension('WEBGL_debug_renderer_info');
                return {webgl2: true, backing_pixels: [canvas.width, canvas.height], device_pixel_ratio: devicePixelRatio,
                    device: extension ? gl.getParameter(extension.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER)}; }""")
            check(report["graphics"]["webgl2"], "The actual public game has a WebGL2 renderer")

            progress("Explicitly resume with Escape; no automatic resume retries")
            page.keyboard.press("Escape")
            walk("s", wait_pause(False))
            check_layout("active exploration")
            page.screenshot(path=str(output / "active.png"))
            wait_pause(False)
            progress("Open the paused field map with M")
            page.keyboard.press("m")
            mapped = wait_pause(True, "map")
            check_layout("the field map")
            page.screenshot(path=str(output / "map.png"))
            page.wait_for_timeout(2200)
            still = fresh_status()
            check(still.get("paused") == "true" and still.get("pauseKind") == "map"
                  and (still["minute"], still["position"]) == (mapped["minute"], mapped["position"]),
                  "Reading the map retains published time and position", before=mapped, after=still)
            progress("Close the map with M and prove a second ordinary resume")
            page.keyboard.press("m")
            walk("w", wait_pause(False))
            check(fresh_status().get("paused") == "false", "The second movement remains active before the final manual pause")
            page.keyboard.press("Escape")
            report["final_status"] = wait_pause(True, "pause")
            check(report["runtime_error_count"] == 0, "The exercised public session has no JavaScript or Godot runtime errors")
            context.close()
            report["status"] = "passed"
        return 0
    except Exception as failure:
        report["error"] = f"{type(failure).__name__}: {failure}"
        print("LIVE CHECK FAILED: " + report["error"], flush=True)
        return 1
    finally:
        if previous_tempdir is None:
            os.environ.pop("TMPDIR", None)
        else:
            os.environ["TMPDIR"] = previous_tempdir
        report["elapsed_seconds"] = round(time.monotonic() - started, 3)
        report["passed_checks"] = sum(check["passed"] for check in report["checks"])
        report_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    raise SystemExit(main())
