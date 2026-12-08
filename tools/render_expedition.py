#!/usr/bin/env python3
"""Render and exercise the default real-time expedition on a native display.

Linux CI can use xvfb-run -a python3 tools/render_expedition.py. This creates
actual engine screenshots; inspect them separately from the behavioral checks.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import struct
import subprocess
import sys
import uuid

from bootstrap import ROOT, FATAL, ValidationError, cached_engine, check_version, digest, run_engine
from play import graphical_environment


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path)
    parser.add_argument("--renderer", choices=("gl_compatibility", "forward_plus"), default="gl_compatibility")
    parser.add_argument("--output", type=Path, default=ROOT / "reports/local/expedition-render")
    parser.add_argument("--timeout", type=int, default=360)
    args = parser.parse_args()
    if args.timeout <= 0:
        parser.error("--timeout must be a positive number of seconds")
    output = args.output.resolve()
    engine = args.godot.resolve() if args.godot else cached_engine()
    names = ("opening", "dusk", "night", "rain", "ridge", "map")
    expected_files = {f"expedition-{name}.png" for name in names}
    report_path = output / "expedition-render.json"
    run_id = uuid.uuid4().hex
    try:
        output.mkdir(parents=True, exist_ok=True)
        # Only replace this tool's known outputs. Old captures or a successful
        # report must never satisfy a later run that failed to produce evidence.
        for filename in (*expected_files, "expedition-render.json", "render.log"):
            (output / filename).unlink(missing_ok=True)
        check_version(engine, output / "version.log")
        run_engine(engine, ["--headless", "--path", str(ROOT), "--editor", "--import"],
                   "Expedition render resource import", output / "import.log")
        command = [str(engine), "--path", str(ROOT), "--resolution", "1600x1000",
                   "--audio-driver", "Dummy", "--rendering-method", args.renderer,
                   "--", "--expedition-smoke", f"--output={output}", f"--run-id={run_id}"]
        print("ARGV: " + json.dumps(command), flush=True)
        try:
            result = subprocess.run(command, cwd=ROOT, env=graphical_environment(),
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                    text=True, encoding="utf-8", errors="replace", timeout=args.timeout, check=False)
        except subprocess.TimeoutExpired as error:
            text = error.stdout or b""
            if isinstance(text, bytes):
                text = text.decode("utf-8", errors="replace")
            (output / "render.log").write_text(text + "\nTIMEOUT\n", encoding="utf-8")
            raise ValidationError("Rendered expedition timed out; see render.log") from error
        (output / "render.log").write_text(result.stdout, encoding="utf-8")
        if result.returncode or FATAL.search(result.stdout):
            raise ValidationError(f"Rendered expedition failed ({result.returncode}):\n{result.stdout[-6000:]}")
        summary = re.search(r"EXPEDITION RENDER: (\d+) checks, 0 failures", result.stdout)
        if summary is None:
            raise ValidationError("Rendered run did not report completed passing checks")
        report = json.loads(report_path.read_text(encoding="utf-8"))
        if (report["status"] != "passed" or report["failures"] or report["checks"] < 20
                or report["checks"] != int(summary.group(1)) or report["run_id"] != run_id):
            raise ValidationError("Rendered behavioral checks did not pass")
        if report["renderer"] != args.renderer or report["display"] == "headless":
            raise ValidationError("Observed display/renderer does not match the requested graphical review")
        if {capture["file"] for capture in report["captures"]} != expected_files or len(report["captures"]) != len(expected_files):
            raise ValidationError("Capture manifest does not contain exactly the required views")
        for entry in report["captures"]:
            capture = output / entry["file"]
            if not capture.is_file() or capture.stat().st_size < 1000:
                raise ValidationError(f"Rendered capture missing: {capture.name}")
            header = capture.read_bytes()[:24]
            if header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
                raise ValidationError(f"Rendered capture is not a PNG: {capture.name}")
            pixels = list(struct.unpack(">II", header[16:24]))
            if pixels != entry["pixels"] or pixels != report["resolution"]:
                raise ValidationError(f"Capture dimensions disagree with the rendered viewport: {capture.name}")
            entry["sha256"] = digest(capture)
        revision = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT,
                                  capture_output=True, text=True, timeout=10, check=False)
        report["git_commit"] = revision.stdout.strip() if revision.returncode == 0 else "unavailable"
        report["requested_renderer"] = args.renderer
        report_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
        print(f"[pass] {report['checks']} rendered expedition checks")
        print(f"Renderer: {report['renderer']} / {report['device']}")
        print("Inspect the PNGs. This does not certify production art or target hardware performance.")
        return 0
    except (ValidationError, OSError, ValueError, KeyError, TypeError, struct.error, subprocess.TimeoutExpired) as error:
        print(str(error), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
