#!/usr/bin/env python3
"""Capture actual native frames of the expanded basin and one timed repair.

Uses declared save-position fixtures; public journey tests establish traversal.
Linux CI: xvfb-run -a python3 tools/render_atlas.py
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

FILES = {
    "atlas-overview.png", "atlas-refuge-damaged.png", "atlas-refuge-restored.png",
    "atlas-ash-crown.png", "atlas-glass-spire.png", "atlas-reed-observatory.png", "atlas-basalt-archive.png",
}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path)
    parser.add_argument("--output", type=Path, default=ROOT / "reports/local/atlas-gallery")
    parser.add_argument("--timeout", type=int, default=900)
    args = parser.parse_args()
    output = args.output.resolve()
    engine = args.godot.resolve() if args.godot else cached_engine()
    run_id = uuid.uuid4().hex
    try:
        if args.timeout <= 0:
            raise ValidationError("The render timeout must be positive")
        output.mkdir(parents=True, exist_ok=True)
        for name in (*FILES, "atlas-gallery.json", "render.log"):
            (output / name).unlink(missing_ok=True)
        check_version(engine, output / "version.log")
        run_engine(engine, ["--headless", "--path", str(ROOT), "--editor", "--import"],
                   "Atlas resource import", output / "import.log")
        command = [str(engine), "--path", str(ROOT), "--resolution", "1600x1000",
                   "--audio-driver", "Dummy", "--rendering-method", "gl_compatibility",
                   "--script", "tests/expedition_atlas_render.gd", "--", "--integration-test",
                   f"--output={output}", f"--run-id={run_id}"]
        result, seconds = run_rendered(command, output, args.timeout)
        if result.returncode or FATAL.search(result.stdout):
            raise ValidationError(f"Atlas capture failed ({result.returncode}):\n{result.stdout[-6000:]}")
        match = re.search(r"ATLAS GALLERY: (\d+) checks, 0 failures", result.stdout)
        report_path = output / "atlas-gallery.json"
        report = json.loads(report_path.read_text())
        if (not match or report["checks"] != int(match.group(1)) or report["status"] != "passed"
                or report["failures"] or report["run_id"] != run_id):
            raise ValidationError("Gallery checks did not complete successfully")
        if (report["display"] == "headless" or report["resolution"] != [1600, 1000]
                or report["renderer"] != "gl_compatibility"):
            raise ValidationError("Gallery requires actual native 1600 × 1000 Compatibility frames")
        if len(report["captures"]) != len(FILES) or {entry["file"] for entry in report["captures"]} != FILES:
            raise ValidationError("The gallery did not produce every required location")
        for entry in report["captures"]:
            path = output / entry["file"]
            header = path.read_bytes()[:24]
            if header[:8] != b"\x89PNG\r\n\x1a\n" or list(struct.unpack(">II", header[16:24])) != [1600, 1000]:
                raise ValidationError("Invalid gallery image: " + entry["file"])
            entry["sha256"] = digest(path)
        revision = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True, text=True, timeout=10, check=True)
        report["git_commit"] = revision.stdout.strip()
        report["launcher_seconds"] = seconds
        report_path.write_text(json.dumps(report, indent=2) + "\n")
        print(f"[pass] Atlas gallery: {report['checks']} checks; {len(FILES)} actual native frames")
        print(f"Renderer: {report['renderer']} / {report['device']}; inspect the images before art acceptance.")
        return 0
    except (OSError, ValueError, KeyError, ValidationError, struct.error, subprocess.SubprocessError) as error:
        print(f"ATLAS CAPTURE FAILED: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
