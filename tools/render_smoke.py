#!/usr/bin/env python3
"""Exercise the historical M1 presentation; needs a display.

The current expedition uses tools/render_expedition.py for rendered browser
acceptance. This retained harness explicitly opens the legacy benchmark scene.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import subprocess
import sys
import time

from bootstrap import ROOT, FATAL, ValidationError, cached_engine, check_version, run_engine
from play import graphical_environment


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path)
    parser.add_argument("--output", type=Path, default=ROOT / "reports/local")
    parser.add_argument("--renderer", choices=("gl_compatibility", "forward_plus"), default="gl_compatibility")
    parser.add_argument("--timeout", type=int, default=300)
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    engine = args.godot.resolve() if args.godot else cached_engine()
    try:
        check_version(engine, output / "render-version.log")
        # A new GLB may have a committed sidecar but no current imported scene.
        # Reconcile resources before accepting native evidence from this checkout.
        run_engine(engine, ["--headless", "--path", str(ROOT), "--editor", "--import"],
                   "Render resource import", output / "render-import.log")
        command = [str(engine), "--path", str(ROOT), "res://scenes/legacy_benchmark.tscn", "--resolution", "1600x1000",
                   "--audio-driver", "Dummy", "--rendering-method", args.renderer,
                   "--", "--smoke-test", f"--output={output}"]
        started = time.monotonic()
        print("ARGV: " + json.dumps(command), flush=True)
        try:
            process = subprocess.run(command, cwd=ROOT, env=graphical_environment(),
                                     stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                     text=True, timeout=args.timeout, check=False)
        except subprocess.TimeoutExpired as error:
            diagnostic = error.stdout or b""
            if isinstance(diagnostic, bytes):
                diagnostic = diagnostic.decode("utf-8", errors="replace")
            (output / "render-smoke.log").write_text(diagnostic + "\nTIMEOUT\n", encoding="utf-8")
            raise ValidationError(f"Render smoke exceeded {args.timeout}s. See {output / 'render-smoke.log'}") from error
        (output / "render-smoke.log").write_text(process.stdout, encoding="utf-8")
        if process.returncode or FATAL.search(process.stdout):
            raise ValidationError(f"Render smoke failed ({process.returncode}).\n{process.stdout[-5000:]}")
        report = json.loads((output / "render-smoke.json").read_text())
        if report["failures"]:
            raise ValidationError(str(report["failures"]))
        for name in ("witness-nine-low.png", "witness-nine-high.png", "witness-nine-rain.png"):
            if not (output / name).is_file():
                raise ValidationError(f"Capture missing: {name}")
        print(f"[pass] {report['checks']} rendered checks in {time.monotonic()-started:.1f}s")
        print(f"Renderer: {report['renderer']} / {report['device']}")
        print("Timing is specific to this device; inspect the PNGs before approving artwork.")
        return 0
    except (ValidationError, OSError, ValueError, KeyError) as error:
        print(str(error), file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
