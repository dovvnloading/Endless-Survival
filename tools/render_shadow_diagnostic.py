#!/usr/bin/env python3
"""Capture a short, fixed-pose directional-shadow comparison in the real scene.

Run on a native display, or use:
    xvfb-run -a -s "-screen 0 1600x1000x24" python3 tools/render_shadow_diagnostic.py

Every image is diagnostic only. Compare terrain bands and prop contact before
selecting production settings; this tool never changes the production defaults.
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
from render_expedition import run_rendered

CASES = ("A-reference", "B-normal-4", "C-normal-8", "D-depth-0p60", "E-range-60", "F-terrain-casters-off", "G-sun-shadows-off", "H-plain-ground")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path)
    parser.add_argument("--renderer", choices=("gl_compatibility", "forward_plus"), default="gl_compatibility")
    parser.add_argument("--output", type=Path, default=ROOT / "reports/local/shadow-diagnostic")
    parser.add_argument("--timeout", type=int, default=300)
    args = parser.parse_args()
    if args.timeout <= 0:
        parser.error("--timeout must be positive")
    output = args.output.resolve()
    engine = args.godot.resolve() if args.godot else cached_engine()
    expected_files = {f"shadow-{name}.png" for name in CASES}
    report_path = output / "shadow-diagnostic.json"
    run_id = uuid.uuid4().hex
    try:
        output.mkdir(parents=True, exist_ok=True)
        for filename in (*expected_files, report_path.name, "render.log"):
            (output / filename).unlink(missing_ok=True)
        check_version(engine, output / "version.log")
        run_engine(engine, ["--headless", "--path", str(ROOT), "--editor", "--import"],
                   "Shadow diagnostic resource import", output / "import.log")
        command = [str(engine), "--path", str(ROOT), "--resolution", "1600x1000",
                   "--audio-driver", "Dummy", "--rendering-method", args.renderer,
                   "--script", "tests/expedition_shadow_diagnostic.gd", "--", "--integration-test",
                   f"--output={output}", f"--run-id={run_id}"]
        print("ARGV: " + json.dumps(command), flush=True)
        result, seconds = run_rendered(command, output, args.timeout)
        if result.returncode or FATAL.search(result.stdout):
            raise ValidationError(f"Shadow diagnostic failed ({result.returncode}):\n{result.stdout[-6000:]}")
        summary = re.search(r"EXPEDITION SHADOW DIAGNOSTIC: (\d+) checks, 0 failures", result.stdout)
        if summary is None:
            raise ValidationError("Shadow diagnostic did not complete its evidence checks")
        report = json.loads(report_path.read_text(encoding="utf-8"))
        if (report["status"] != "completed" or report["failures"] or report["run_id"] != run_id
                or report["checks"] != int(summary.group(1)) or report["checks"] < 35):
            raise ValidationError("Shadow comparison evidence checks did not complete successfully")
        if (report["visual_acceptance"] is not False or report["production_source_modified"] is not False
                or report["renderer"] != args.renderer or report["display"] == "headless"
                or report["resolution"] != [1600, 1000]):
            raise ValidationError("Shadow report has incorrect diagnostic scope, renderer, display, or resolution")
        if ({entry["file"] for entry in report["captures"]} != expected_files
                or len(report["captures"]) != len(expected_files)):
            raise ValidationError("Shadow comparison does not contain the complete eight-case matrix")
        for entry in report["captures"]:
            if (entry["diagnostic_only"] is not True or entry["visual_acceptance"] is not False
                    or entry["state_sha256"] != report["fixed_state_sha256"]
                    or entry["camera_sha256"] != report["fixed_camera_sha256"]):
                raise ValidationError(f"Diagnostic scope or fixed state/pose changed in {entry['file']}")
            capture = output / entry["file"]
            if not capture.is_file() or capture.stat().st_size < 1000:
                raise ValidationError(f"Shadow capture missing: {capture.name}")
            header = capture.read_bytes()[:24]
            if header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
                raise ValidationError(f"Shadow capture is not a PNG: {capture.name}")
            pixels = list(struct.unpack(">II", header[16:24]))
            if pixels != [1600, 1000] or pixels != entry["pixels"]:
                raise ValidationError(f"Shadow capture dimensions changed: {capture.name}")
            entry["sha256"] = digest(capture)
        revision = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT,
                                  capture_output=True, text=True, timeout=10, check=False)
        if revision.returncode:
            raise ValidationError("Cannot establish the source commit for shadow evidence")
        report["git_commit"] = revision.stdout.strip()
        report["requested_renderer"] = args.renderer
        report["launcher_seconds"] = seconds
        report["timeout_seconds"] = args.timeout
        report["source_sha256"] = {name: digest(ROOT / name) for name in (
            "project.godot",
            "tests/expedition_shadow_diagnostic.gd", "tools/render_shadow_diagnostic.py",
            "src/presentation/expedition_view.gd", "src/presentation/expedition_terrain.gd",
            "src/presentation/expedition_camera.gd", "src/presentation/shaders/expedition_ground.gdshader")}
        report_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
        print(f"[complete] Eight diagnostic captures; {report['checks']} evidence checks")
        print(f"Renderer: {report['renderer']} / {report['device']}; source: {report['git_commit']}")
        print("No candidate is visually accepted. Inspect terrain banding and prop/character contact in the PNGs.")
        return 0
    except (ValidationError, OSError, ValueError, KeyError, TypeError, struct.error, subprocess.TimeoutExpired) as error:
        print(str(error), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
