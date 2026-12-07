#!/usr/bin/env python3
"""Acquire the pinned Standard editor and import the project using only stdlib.

No package manager, asset generator, shell hook, or game is launched. Pass
--no-import to acquire/version-check only. All tool-owned data stays in this
checkout; this does not alter HOME or install anything system-wide.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import sys
import time
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / "tools" / ".cache"
VERSION = "4.5.1"
ENGINE_VERSION = "4.5.1.stable.official.f62fdbde1"
RELEASE = f"https://github.com/godotengine/godot-builds/releases/download/{VERSION}-stable"
# Retrieved from the official release on 2026-12-07. Pinning the manifest also
# prevents a changed upstream checksum from silently blessing different bytes.
SUMS_SHA256 = "3e330c660b0d6dc21e57508ae34ba0f77d66007173ea3d9e99adc7af37a6d4c7"
ARCHIVES = {
    "linux.x86_64": "5bccbed65a94b82c7c319fdb15719ee8113a6e503976cc54e16f1c61fe95f3d74e5e40b8449b5bb89ff7f424574c20af01a4f5ef08b389e4dc338b245185b0b9",
    "linux.arm64": "9d55e9cdccaa4b6528d0b39824d51c47987667babffbab7f83b05fba2ece842a59752b84128332421c9d261fe06846b88480f3b0171af255ea99383d3bc96b2c",
    "win64.exe": "ab84df90ead5a888530faaabe744a27678ef7635068883900174fae37f7fc6178d033b551d88963c7dc2466580915a582bbc79aca97c19085900655761f56a27",
}
ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
FATAL = re.compile(r"(?im)^\s*(?:SCRIPT ERROR|ERROR|FATAL ERROR|Parse Error|Compile Error|FAIL):")


class ValidationError(RuntimeError):
    """A reproducibility or validation gate failed."""


def digest(path: Path, algorithm: str = "sha256") -> str:
    result = hashlib.new(algorithm)
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            result.update(block)
    return result.hexdigest()


def isolated_environment() -> dict[str, str]:
    """Pass known OS necessities, not account credentials, to the editor."""
    if sys.platform not in ("linux", "win32"):
        raise ValidationError("Automated import/validation supports Linux and Windows. macOS user-data isolation is not yet validated.")
    environment = {
        key: os.environ[key]
        for key in ("PATH", "LANG", "LC_ALL", "SYSTEMROOT", "WINDIR", "COMSPEC", "PATHEXT")
        if key in os.environ
    }
    directories = {
        "XDG_DATA_HOME": CACHE / "userdata",
        "XDG_CONFIG_HOME": CACHE / "config",
        "XDG_CACHE_HOME": CACHE / "cache",
        "APPDATA": CACHE / "userdata",
        "LOCALAPPDATA": CACHE / "cache",
        "TMPDIR": CACHE / "tmp",
        "TEMP": CACHE / "tmp",
        "TMP": CACHE / "tmp",
    }
    for key, directory in directories.items():
        directory.mkdir(parents=True, exist_ok=True)
        environment[key] = str(directory)
    return environment


def run_engine(engine: Path, arguments: list[str], label: str, log: Path,
               timeout: int = 300) -> str:
    """Godot can exit zero on script errors; diagnostics are part of the gate."""
    log.parent.mkdir(parents=True, exist_ok=True)
    started = time.monotonic()
    command = [str(engine), *arguments]
    trace = "ARGV: " + json.dumps(command) + "\n"
    print(trace.rstrip(), flush=True)
    try:
        process = subprocess.run(
            command, cwd=ROOT, env=isolated_environment(),
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True, encoding="utf-8", errors="replace", timeout=timeout,
            check=False,
        )
    except subprocess.TimeoutExpired as error:
        output = error.stdout or b""
        if isinstance(output, bytes):
            output = output.decode("utf-8", errors="replace")
        log.write_text(trace + "RESULT: timeout\n" + output, encoding="utf-8")
        raise ValidationError(f"{label} timed out after {timeout}s; see {log.relative_to(ROOT)}") from error
    output = ANSI.sub("", process.stdout)
    log.write_text(trace + f"EXIT: {process.returncode}\nSECONDS: {time.monotonic() - started:.6f}\n" + output,
                   encoding="utf-8")
    if process.returncode or FATAL.search(output):
        tail = "\n".join(output.splitlines()[-24:])
        raise ValidationError(f"{label} failed (exit {process.returncode}); see {log.relative_to(ROOT)}\n{tail}")
    print(f"[pass] {label} ({time.monotonic() - started:.2f}s)")
    return output


def check_version(engine: Path, log: Path) -> str:
    if not engine.is_file():
        raise ValidationError(f"Godot executable does not exist: {engine}. Run python3 tools/bootstrap.py or supply --godot.")
    output = run_engine(engine, ["--version"], "Pinned engine version", log, timeout=30).strip()
    if output != ENGINE_VERSION:
        raise ValidationError(f"Expected Standard editor {ENGINE_VERSION}; received {output!r}")
    return output


def platform_key() -> str:
    machine = platform.machine().lower()
    if sys.platform == "linux":
        if machine in ("x86_64", "amd64"):
            return "linux.x86_64"
        if machine in ("aarch64", "arm64"):
            return "linux.arm64"
    if sys.platform == "win32" and machine in ("x86_64", "amd64"):
        return "win64.exe"
    raise ValidationError(f"No validated bootstrap for {sys.platform}/{machine}. Linux x86_64/arm64 and Windows x64 are supported.")


def cached_engine() -> Path:
    return CACHE / f"godot-{VERSION}" / f"Godot_v{VERSION}-stable_{platform_key()}"


def download_verified(url: str, target: Path, expected: str,
                      algorithm: str, limit: int) -> None:
    if target.is_file() and digest(target, algorithm) == expected:
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_name(target.name + ".part")
    try:
        request = urllib.request.Request(url, headers={"User-Agent": "Endless-Survival-bootstrap/1"})
        with urllib.request.urlopen(request, timeout=45) as response, temporary.open("wb") as output:
            total = 0
            while block := response.read(1024 * 1024):
                total += len(block)
                if total > limit:
                    raise ValidationError(f"Download exceeds the expected size limit: {target.name}")
                output.write(block)
        if digest(temporary, algorithm) != expected:
            raise ValidationError(f"Checksum mismatch for {target.name}; downloaded bytes were not executed.")
        temporary.replace(target)
    finally:
        temporary.unlink(missing_ok=True)


def acquire_engine() -> Path:
    key = platform_key()
    directory = CACHE / f"godot-{VERSION}"
    manifest = directory / "SHA512-SUMS.txt"
    download_verified(f"{RELEASE}/SHA512-SUMS.txt", manifest, SUMS_SHA256, "sha256", 1024 * 1024)
    archive_name = f"Godot_v{VERSION}-stable_{key}.zip"
    expected = ARCHIVES[key]
    official = {}
    for line in manifest.read_text(encoding="utf-8").splitlines():
        fields = line.split(maxsplit=1)
        if len(fields) == 2:
            official[fields[1].lstrip("*")] = fields[0]
    if official.get(archive_name) != expected:
        raise ValidationError("Pinned archive digest disagrees with the pinned official manifest.")
    archive = directory / archive_name
    print(f"Checking official Godot {VERSION} archive ({key})...")
    download_verified(f"{RELEASE}/{archive_name}", archive, expected, "sha512", 300 * 1024 * 1024)
    engine = cached_engine()
    # Extract only the expected executable, never paths or executable hooks from
    # an archive. Re-extract on each bootstrap to repair a modified local binary.
    with zipfile.ZipFile(archive) as source:
        member = source.getinfo(engine.name)
        if member.file_size > 400 * 1024 * 1024 or member.is_dir():
            raise ValidationError("Unexpected engine archive member.")
        temporary = engine.with_name(engine.name + ".part")
        with source.open(member) as incoming, temporary.open("wb") as output:
            shutil.copyfileobj(incoming, output)
        temporary.chmod(0o755)
        temporary.replace(engine)
    return engine


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, help="Use an existing exact-version Standard editor instead of downloading.")
    parser.add_argument("--no-import", action="store_true", help="Acquire/version-check only; do not import project resources.")
    options = parser.parse_args()
    try:
        engine = options.godot.resolve() if options.godot else acquire_engine()
        check_version(engine, CACHE / "bootstrap-version.log")
        if not options.no_import:
            run_engine(engine, ["--headless", "--path", str(ROOT), "--editor", "--import",
                                "--log-file", str(CACHE / "bootstrap-engine.log")],
                       "Resource import", CACHE / "bootstrap-import.log")
        print(f"Engine: {engine}")
        print("Next: python3 tools/validate.py" + (f' --godot "{engine}"' if options.godot else ""))
        return 0
    except (OSError, ValueError, KeyError, zipfile.BadZipFile, ValidationError) as error:
        print(f"BOOTSTRAP FAILED: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
