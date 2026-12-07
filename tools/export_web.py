#!/usr/bin/env python3
"""Build the pinned single-threaded Godot browser edition into build/web.

Uses Python's standard library and the existing exact-version Standard editor.
First use verifies the official 4.5.1 template archive, extracts only the two
small non-threaded Web templates, and removes the large download. Cached ZIPs
are checksum-verified on every invocation. No system installation or publishing.

Run bootstrap.py and validate.py first. This command imports resources, exports
to staging, checks the actual runtime payloads and local page references, then
replaces build/web. It does not claim a browser playtest or performance result.
"""

from __future__ import annotations

import argparse
import configparser
from datetime import datetime, timezone
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path, PurePosixPath
import re
import shutil
import subprocess
import sys
import tempfile
from urllib.parse import unquote, urlsplit
import zipfile

from bootstrap import (CACHE, ROOT, VERSION, RELEASE, SUMS_SHA256, ValidationError,
                       cached_engine, check_version, digest, download_verified,
                       run_engine)
from validate import validate_assets

TEMPLATE_DIRECTORY = CACHE / "web-templates" / VERSION
ARCHIVE_NAME = f"Godot_v{VERSION}-stable_export_templates.tpz"
# Official SHA512-SUMS.txt, itself pinned by bootstrap.SUMS_SHA256.
ARCHIVE_SHA512 = "8a65c73541184fbcf1a7afedb37c9c15ed0f3babdaafe36ff47ccc515548ac84bc7563ba5b94c253e6085b121ac608b7e03d35dfc0b2c8c690a646a8755b57e5"
# Extracted from that verified official archive on 2026-12-07. The narrow CI
# cache needs only these 19.4 MB of ZIPs, not the 1.36 GB all-platform archive.
TEMPLATE_SHA256 = {
    "web_nothreads_debug.zip": "db624373952bdbffef4476b248fb70e89a483b525ac6de4438bee31ca2924728",
    "web_nothreads_release.zip": "7f6c5efc9952f6f02509adfb92298161c0152a1f6a81c0bf9b9f4f913676e9c8",
}
SUPPORT_FILES = {
    "site.css": ROOT / "web/site.css",
    "site.js": ROOT / "web/site.js",
    "favicon.svg": ROOT / "web/favicon.svg",
    "cover.png": ROOT / "docs/media/m1-witness-nine-detail.png",
}
RUNTIME_FILES = {
    "index.js": "godot.js",
    "index.wasm": "godot.wasm",
    "index.audio.worklet.js": "godot.audio.worklet.js",
    "index.audio.position.worklet.js": "godot.audio.position.worklet.js",
}
OUTPUT = ROOT / "build/web"
REPORTS = ROOT / "reports/local"
OFFICIAL_REFERENCES = [
    "https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_web.html",
    "https://docs.godotengine.org/en/4.5/tutorials/platform/web/customizing_html5_shell.html",
    "https://github.com/godotengine/godot/blob/4.5.1-stable/platform/web/export/export_plugin.cpp",
]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ValidationError(message)


def acquire_templates() -> dict[str, dict[str, str | int]]:
    """Never trust a cache hit without checking the pinned member digest."""
    TEMPLATE_DIRECTORY.mkdir(parents=True, exist_ok=True)
    missing = [name for name, expected in TEMPLATE_SHA256.items()
               if not (TEMPLATE_DIRECTORY / name).is_file()
               or digest(TEMPLATE_DIRECTORY / name) != expected]
    archive = TEMPLATE_DIRECTORY / ARCHIVE_NAME
    if missing:
        sums = CACHE / f"godot-{VERSION}" / "SHA512-SUMS.txt"
        download_verified(f"{RELEASE}/SHA512-SUMS.txt", sums, SUMS_SHA256,
                          "sha256", 1024 * 1024)
        official = {}
        for line in sums.read_text(encoding="utf-8").splitlines():
            fields = line.split(maxsplit=1)
            if len(fields) == 2:
                official[fields[1].lstrip("*")] = fields[0]
        require(official.get(ARCHIVE_NAME) == ARCHIVE_SHA512,
                "Pinned template digest disagrees with the official pinned manifest")
        print("Checking official 4.5.1 export templates (first download: 1.36 GB)...", flush=True)
        download_verified(f"{RELEASE}/{ARCHIVE_NAME}", archive, ARCHIVE_SHA512,
                          "sha512", 1600 * 1024 * 1024)
        with zipfile.ZipFile(archive) as source:
            require(source.read("templates/version.txt") == b"4.5.1.stable\n",
                    "Unexpected export-template version")
            for name, expected in TEMPLATE_SHA256.items():
                member = source.getinfo("templates/" + name)
                require(not member.is_dir() and 0 < member.file_size < 64 * 1024 * 1024,
                        f"Unexpected template member: {name}")
                target = TEMPLATE_DIRECTORY / name
                temporary = target.with_name(name + ".part")
                try:
                    with source.open(member) as incoming, temporary.open("wb") as outgoing:
                        shutil.copyfileobj(incoming, outgoing)
                    require(digest(temporary) == expected, f"Template checksum mismatch: {name}")
                    temporary.replace(target)
                finally:
                    temporary.unlink(missing_ok=True)
    metadata = {}
    for name, expected in TEMPLATE_SHA256.items():
        path = TEMPLATE_DIRECTORY / name
        require(path.is_file() and digest(path) == expected, f"Invalid cached template: {name}")
        metadata[name] = {"sha256": expected, "bytes": path.stat().st_size}
    # Only remove this tool's all-platform cache after both compact outputs pass.
    archive.unlink(missing_ok=True)
    print("[pass] Both official single-threaded Web templates verified")
    return metadata


def config_file(path: Path) -> configparser.ConfigParser:
    config = configparser.ConfigParser(interpolation=None)
    config.optionxform = str
    # Godot permits root keys such as config_version before its first section.
    config.read_string("[__godot_root__]\n" + path.read_text(encoding="utf-8"), source=str(path))
    return config


def preset_contract() -> dict[str, str | bool]:
    presets = config_file(ROOT / "export_presets.cfg")
    sections = [name for name in presets.sections()
                if presets.get(name, "name", fallback="") == '"Web"']
    require(len(sections) == 1, "Exactly one Web export preset is required")
    section = sections[0]
    options = presets[section + ".options"]
    require(presets[section].get("platform") == '"Web"', "Web preset has the wrong platform")
    for key in ("variant/thread_support", "variant/extensions_support",
                "progressive_web_app/enabled", "progressive_web_app/ensure_cross_origin_isolation_headers"):
        require(options.get(key) == "false", f"Browser preset must disable {key}")
    for mode in ("debug", "release"):
        path = f'"res://tools/.cache/web-templates/{VERSION}/web_nothreads_{mode}.zip"'
        require(options.get(f"custom_template/{mode}") == path,
                f"Web {mode} preset must use the verified local single-threaded template")
    require(options.get("html/custom_html_shell") == '"res://web/shell.html"',
            "Web preset must use web/shell.html")
    for name in presets.sections():
        if re.fullmatch(r"preset\.\d+", name):
            excluded = presets[name].get("exclude_filter", "").strip('"').split(",")
            require("web/*" in excluded, f"{name} must exclude the browser shell from game packs")
    project = config_file(ROOT / "project.godot")
    rendering = project["rendering"]
    require(rendering.get("renderer/rendering_method") == '"gl_compatibility"',
            "The browser build requires the Compatibility renderer")
    require(rendering.get("renderer/rendering_method.web", '"gl_compatibility"') == '"gl_compatibility"',
            "A Web renderer override must remain Compatibility")
    return {"preset": "Web", "renderer": "gl_compatibility", "threads": False,
            "extensions": False, "pwa": False, "cross_origin_isolation_required": False}


def source_support() -> None:
    shell = ROOT / "web/shell.html"
    require(shell.is_file() and not shell.is_symlink(), "Missing regular source web/shell.html")
    html = shell.read_text(encoding="utf-8")
    require("$GODOT_URL" in html and "$GODOT_CONFIG" in html,
            "The source shell must retain Godot's URL and configuration placeholders")
    for name, path in SUPPORT_FILES.items():
        require(path.is_file() and not path.is_symlink() and 0 < path.stat().st_size < 32 * 1024 * 1024,
                f"Missing/invalid browser support source for {name}: {path.relative_to(ROOT)}")


class PageReferences(HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.references: list[str] = []
        self.scripts: list[str] = []
        self.canvases = 0
        self.has_base = False

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        values = dict(attrs)
        if tag == "base":
            self.has_base = True
        if tag == "canvas":
            self.canvases += 1
        if tag in ("script", "img", "source") and values.get("src"):
            self.references.append(values["src"])
            if tag == "script":
                self.scripts.append(values["src"])
        if tag == "link" and values.get("href"):
            self.references.append(values["href"])


def local_reference(folder: Path, value: str) -> str | None:
    """Runtime assets must work below a GitHub repository URL, not only / ."""
    if value.startswith("#"):
        return None
    url = urlsplit(value)
    decoded = unquote(url.path)
    path = PurePosixPath(decoded)
    require(not url.scheme and not url.netloc and decoded and not path.is_absolute()
            and ".." not in path.parts and "\\" not in decoded and "%" not in decoded,
            f"Runtime asset must be a safe relative file reference: {value}")
    target = folder.joinpath(*path.parts)
    require(target.is_file() and not target.is_symlink(), f"Missing referenced browser asset: {value}")
    return path.as_posix()


def validate_output(folder: Path, template: Path) -> dict:
    required = {"index.html", "index.pck", "index.png", *RUNTIME_FILES, *SUPPORT_FILES}
    allowed = required | {".nojekyll"}
    actual = {path.name for path in folder.iterdir()}
    require(required <= actual, "Missing web output: " + ", ".join(sorted(required - actual)))
    require(actual <= allowed, "Unexpected/stale web output: " + ", ".join(sorted(actual - allowed)))
    for path in folder.iterdir():
        require(path.is_file() and not path.is_symlink(), f"Invalid web output file: {path.name}")
        require(path.name == ".nojekyll" or path.stat().st_size > 0, f"Empty web output: {path.name}")
    with (folder / "index.pck").open("rb") as source:
        require(source.read(4) == b"GDPC" and (folder / "index.pck").stat().st_size > 1024,
                "Web payload is not a nonempty Godot resource pack")
    with (folder / "index.wasm").open("rb") as source:
        require(source.read(8) == b"\x00asm\x01\x00\x00\x00", "Invalid WebAssembly module header")
    # The engine, Wasm and audio helpers must be byte-identical to the verified
    # non-threaded official template. This also rejects a substituted threaded
    # engine, without pretending that searching minified JS for 'threads' proves it.
    with zipfile.ZipFile(template) as archive:
        for output_name, template_name in RUNTIME_FILES.items():
            expected = hashlib.sha256(archive.read(template_name)).hexdigest()
            require(digest(folder / output_name) == expected,
                    f"Runtime differs from pinned single-threaded template: {output_name}")
    for name, source in SUPPORT_FILES.items():
        require(digest(folder / name) == digest(source), f"Support copy differs from source: {name}")
    html = (folder / "index.html").read_text(encoding="utf-8")
    require("<!doctype html" in html.lower() and "</html>" in html.lower(), "Malformed HTML shell")
    require(not re.search(r"\$GODOT_[A-Z_]+", html), "Unexpanded Godot shell placeholder")
    match = re.search(r"\bGODOT_CONFIG\s*=\s*", html)
    require(match is not None, "Shell must expose const/window.GODOT_CONFIG for build validation")
    config, _ = json.JSONDecoder().raw_decode(html[match.end():].lstrip())
    require(isinstance(config, dict) and config.get("executable") == "index", "Wrong engine basename")
    require(config.get("gdextensionLibs") == [] and not config.get("serviceWorker")
            and config.get("ensureCrossOriginIsolationHeaders") is False,
            "Unexpected extensions, PWA worker or cross-origin-isolation workaround")
    require(not re.search(r"\bGODOT_THREADS_ENABLED\s*=\s*true\b", html), "Threaded shell configuration")
    for name in ("index.pck", "index.wasm"):
        require(config.get("fileSizes", {}).get(name) == (folder / name).stat().st_size,
                f"Shell file size is stale for {name}")
    parser = PageReferences()
    parser.feed(html)
    require(not parser.has_base, "HTML base elements invalidate relative Pages-path validation")
    require(parser.canvases == 1 and "index.js" in parser.scripts, "Shell needs one canvas and index.js")
    references = set()
    for value in parser.references:
        reference = local_reference(folder, value)
        if reference:
            references.add(reference)
    css = (folder / "site.css").read_text(encoding="utf-8")
    for match in re.finditer(r"url\(\s*(['\"]?)([^)'\"]+)\1\s*\)", css):
        reference = local_reference(folder, match.group(2).strip())
        if reference:
            references.add(reference)
    files = [{"path": path.name, "bytes": path.stat().st_size, "sha256": digest(path)}
             for path in sorted(folder.iterdir())]
    return {"files": files, "total_bytes": sum(item["bytes"] for item in files),
            "validated_local_references": sorted(references), "configuration": config,
            "official_runtime_bytes_match": True, "browser_playtest": False}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, help="Existing exact-version Standard editor; defaults to bootstrap cache.")
    parser.add_argument("--debug", action="store_true", help="Use the verified non-threaded debug template.")
    parser.add_argument("--templates-only", action="store_true", help="Verify/acquire only the two Web template ZIPs.")
    options = parser.parse_args()
    REPORTS.mkdir(parents=True, exist_ok=True)
    report = {"status": "failed", "build_time_utc": datetime.now(timezone.utc).isoformat(),
              "official_references": OFFICIAL_REFERENCES, "published": False}
    try:
        report["templates"] = acquire_templates()
        if options.templates_only:
            report["status"] = "templates_verified"
            return 0
        report["contract"] = preset_contract()
        source_support()
        assets = validate_assets()
        report["asset_models"] = assets["models"]
        engine = options.godot.resolve() if options.godot else cached_engine()
        report["engine"] = check_version(engine, REPORTS / "web-engine-version.log")
        common = ["--headless", "--path", str(ROOT), "--log-file", str(REPORTS / "web-engine.log")]
        run_engine(engine, [*common, "--editor", "--import"], "Web resource import", REPORTS / "web-import.log")
        (ROOT / "build").mkdir(exist_ok=True)
        require(not OUTPUT.is_symlink(), "Refusing a symlink at the managed build/web output")
        require(not OUTPUT.exists() or OUTPUT.is_dir(), "Managed build/web exists but is not a directory")
        mode = "debug" if options.debug else "release"
        template = TEMPLATE_DIRECTORY / f"web_nothreads_{mode}.zip"
        with tempfile.TemporaryDirectory(prefix=".web-export-", dir=ROOT / "build") as temporary:
            staging = Path(temporary)
            run_engine(engine, [*common, f"--export-{mode}", "Web", str(staging / "index.html")],
                       "Single-threaded Web export", REPORTS / "web-export.log")
            for name, source in SUPPORT_FILES.items():
                shutil.copyfile(source, staging / name)
            (staging / ".nojekyll").write_text("", encoding="utf-8")
            report["build"] = validate_output(staging, template)
            # The old playable output survives any import/export/validation failure.
            backup = ROOT / "build/.web-previous"
            require(not backup.exists() and not backup.is_symlink(),
                    "Unexpected build/.web-previous; inspect it before retrying")
            if OUTPUT.exists():
                OUTPUT.rename(backup)
            try:
                staging.rename(OUTPUT)
            except OSError:
                if backup.exists():
                    backup.rename(OUTPUT)
                raise
            if backup.exists():
                shutil.rmtree(backup)
        report["source_revision"] = None
        report["source_worktree_dirty"] = None
        if shutil.which("git"):
            revision = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True,
                                      text=True, check=False)
            report["source_revision"] = revision.stdout.strip() if revision.returncode == 0 else None
            status = subprocess.run(["git", "status", "--porcelain"], cwd=ROOT, capture_output=True,
                                    text=True, check=False)
            report["source_worktree_dirty"] = bool(status.stdout) if status.returncode == 0 else None
        report["mode"] = mode
        report["output"] = "build/web"
        report["status"] = "passed"
        print(f"WEB BUILD PASSED: {report['build']['total_bytes']:,} bytes in build/web")
        print("Serve build/web over HTTP for browser verification; no deployment was performed.")
        return 0
    except (OSError, ValueError, KeyError, TypeError, configparser.Error, zipfile.BadZipFile, ValidationError) as error:
        report["error"] = str(error)
        print(f"WEB BUILD FAILED: {error}", file=sys.stderr)
        return 1
    finally:
        (REPORTS / "web-build.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    raise SystemExit(main())
