#!/usr/bin/env python3
"""Launch the pinned development build with project-local preferences and saves."""
from __future__ import annotations

import argparse
import os
from pathlib import Path
import subprocess
import sys

from bootstrap import ROOT, ValidationError, cached_engine, check_version, isolated_environment, run_engine


def graphical_environment() -> dict[str, str]:
    environment = isolated_environment()
    for key in ("DISPLAY", "WAYLAND_DISPLAY", "XAUTHORITY", "XDG_RUNTIME_DIR",
                "PULSE_SERVER", "LIBGL_ALWAYS_SOFTWARE", "MESA_LOADER_DRIVER_OVERRIDE",
                "VK_ICD_FILENAMES", "GALLIUM_DRIVER"):
        if key in os.environ:
            environment[key] = os.environ[key]
    return environment


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, help="Exact-version Standard Godot editor.")
    parser.add_argument("--editor", action="store_true", help="Open the project editor.")
    parser.add_argument("--renderer", choices=("gl_compatibility", "forward_plus"), default="gl_compatibility")
    args = parser.parse_args()
    engine = args.godot.resolve() if args.godot else cached_engine()
    try:
        check_version(engine, ROOT / "reports/local/play-version.log")
        if not args.editor:
            run_engine(engine, ["--headless", "--path", str(ROOT), "--editor", "--import"],
                       "Play resource import", ROOT / "reports/local/play-import.log")
        command = [str(engine), "--path", str(ROOT), "--rendering-method", args.renderer]
        if args.editor:
            command.append("--editor")
        return subprocess.call(command, cwd=ROOT, env=graphical_environment())
    except ValidationError as error:
        print(f"Launch failed: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
