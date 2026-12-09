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
    "cover.png": ROOT / "docs/media/expedition-opening.png",
}
RUNTIME_FILES = {
    "index.js": "godot.js",
    "index.wasm": "godot.wasm",
    "index.audio.worklet.js": "godot.audio.worklet.js",
    "index.audio.position.worklet.js": "godot.audio.position.worklet.js",
}
OUTPUT = ROOT / "build/web"
REPORTS = ROOT / "reports/local"
RUNTIME_SOURCE_PATHS = ("project.godot", "export_presets.cfg", "scenes", "src", "assets", "web",
                        "docs/media/expedition-opening.png")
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
    require(project["application"].get("run/main_scene") == '"res://scenes/main.tscn"',
            "The browser must start the default real-time expedition scene")
    scene = config_file(ROOT / "scenes/main.tscn")
    script_ids = []
    roots = []
    for section_name in scene.sections():
        attributes = dict(re.findall(r'(\w+)="([^"]*)"', section_name))
        if section_name.startswith("ext_resource ") and attributes.get("type") == "Script" \
                and attributes.get("path") == "res://src/expedition_main.gd":
            script_ids.append(attributes.get("id"))
        if section_name.startswith("node ") and "parent" not in attributes:
            roots.append(section_name)
    require(len(script_ids) == 1 and len(roots) == 1
            and scene[roots[0]].get("script") == f'ExtResource("{script_ids[0]}")',
            "The exported main scene must bind the real-time expedition root, not the historical command scene")
    rendering = project["rendering"]
    require(rendering.get("renderer/rendering_method") == '"gl_compatibility"',
            "The browser build requires the Compatibility renderer")
    require(rendering.get("renderer/rendering_method.web", '"gl_compatibility"') == '"gl_compatibility"',
            "A Web renderer override must remain Compatibility")
    return {"preset": "Web", "runtime_mode": "exploration", "renderer": "gl_compatibility", "threads": False,
            "extensions": False, "pwa": False, "cross_origin_isolation_required": False}


def source_support() -> None:
    shell = ROOT / "web/shell.html"
    require(shell.is_file() and not shell.is_symlink(), "Missing regular source web/shell.html")
    html = shell.read_text(encoding="utf-8")
    require("$GODOT_URL" in html and "$GODOT_CONFIG" in html,
            "The source shell must retain Godot's URL and configuration placeholders")
    require(html.count('<meta name="game-revision" content="development">') == 1
            and html.count('<span id="build-revision"></span>') == 1,
            "The source shell must retain one development revision marker and visible build label")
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
        self.metadata: dict[str, list[str | None]] = {}

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        values = dict(attrs)
        if tag == "base":
            self.has_base = True
        if tag == "canvas":
            self.canvases += 1
        if tag == "meta" and values.get("name"):
            self.metadata.setdefault(values["name"], []).append(values.get("content"))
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


def source_identity() -> dict[str, str | bool]:
    """Require a real checkout identity; an unknown revision cannot be released."""
    revision = subprocess.run(["git", "rev-parse", "HEAD"], cwd=ROOT, capture_output=True,
                              text=True, check=False)
    status = subprocess.run(["git", "status", "--porcelain"], cwd=ROOT, capture_output=True,
                            text=True, check=False)
    require(revision.returncode == 0 and re.fullmatch(r"[0-9a-f]{40}", revision.stdout.strip()) is not None,
            "Cannot establish the exact Git revision for the browser build")
    require(status.returncode == 0, "Cannot establish whether the source worktree is modified")
    files = subprocess.run(["git", "ls-files", "--cached", "--others", "--exclude-standard", "-z", "--",
                            *RUNTIME_SOURCE_PATHS], cwd=ROOT, capture_output=True, text=True, check=False)
    require(files.returncode == 0, "Cannot enumerate browser runtime source inputs")
    source_hash = hashlib.sha256()
    for name in sorted(set(files.stdout.split("\0")) - {""}):
        path = ROOT / name
        require(not path.is_symlink(), f"Runtime source must not be a symlink: {name}")
        # Deleted tracked files remain part of the fingerprint as explicit
        # absences; untracked new runtime inputs are included by ls-files too.
        file_hash = digest(path) if path.is_file() else "deleted"
        source_hash.update(name.encode("utf-8") + b"\0" + file_hash.encode("ascii") + b"\0")
    return {"source_revision": revision.stdout.strip(), "dirty": bool(status.stdout.strip()),
            "source_sha256": source_hash.hexdigest()}


def shell_configuration(html: str) -> tuple[dict, int, int]:
    matches = list(re.finditer(r"\bGODOT_CONFIG\s*=\s*", html))
    require(len(matches) == 1, "Shell must expose exactly one GODOT_CONFIG for build validation")
    start = matches[0].end()
    config, length = json.JSONDecoder().raw_decode(html[start:])
    require(isinstance(config, dict), "Godot shell configuration must be an object")
    return config, start, start + length


def stamp_build(folder: Path, identity: dict[str, str | bool]) -> dict:
    """Bind this shell to this exact resource pack, even across browser caches."""
    payload = folder / "index.pck"
    payload_hash = digest(payload)
    payload_name = f"game-{payload_hash[:12]}.pck"
    require(not (folder / payload_name).exists(), "Unexpected pre-existing content-addressed pack")
    payload.rename(folder / payload_name)
    build = {"format_version": 1, "runtime_mode": "exploration", **identity,
             "payload": {"path": payload_name, "bytes": (folder / payload_name).stat().st_size,
                         "sha256": payload_hash}}
    html_path = folder / "index.html"
    html = html_path.read_text(encoding="utf-8")
    config, start, end = shell_configuration(html)
    require(isinstance(config.get("fileSizes"), dict) and "index.pck" in config["fileSizes"],
            "Fresh Godot export must identify its original resource pack")
    config["mainPack"] = payload_name
    config["fileSizes"].pop("index.pck")
    config["fileSizes"][payload_name] = build["payload"]["bytes"]
    html = html[:start] + json.dumps(config, separators=(",", ":")) + html[end:]
    marker = '<meta name="game-revision" content="development">'
    require(html.count(marker) == 1, "Exported shell lost its development revision marker")
    html = html.replace(marker, f'<meta name="game-revision" content="{identity["source_revision"]}">\n'
                        f'  <meta name="game-source-dirty" content="{str(identity["dirty"]).lower()}">')
    label = str(identity["source_revision"])[:7] + (" · modified" if identity["dirty"] else "")
    require(html.count('<span id="build-revision"></span>') == 1, "Exported shell lost its visible build label")
    html = html.replace('<span id="build-revision"></span>', f'<span id="build-revision">{label}</span>')
    for attribute, name in (("src", "site.js"), ("href", "site.css")):
        reference = f'{attribute}="{name}"'
        require(html.count(reference) == 1, f"Exported shell must reference one {name}")
        html = html.replace(reference, f'{attribute}="{name}?v={digest(folder / name)[:12]}"')
    html_path.write_text(html, encoding="utf-8")
    (folder / "build-info.json").write_text(json.dumps(build, indent=2) + "\n", encoding="utf-8")
    return build


def read_build_info(folder: Path) -> dict:
    """Validate a shipped manifest and payload independently of the checkout."""
    path = folder / "build-info.json"
    require(path.is_file() and not path.is_symlink() and 0 < path.stat().st_size < 16384,
            "Missing or invalid build-info.json; rebuild the real-time browser edition")
    build = json.loads(path.read_text(encoding="utf-8"))
    require(isinstance(build, dict)
            and set(build) == {"format_version", "runtime_mode", "source_revision", "dirty", "source_sha256", "payload"},
            "Browser build identity fields do not match the release contract")
    require(type(build["format_version"]) is int and build["format_version"] == 1
            and build["runtime_mode"] == "exploration", "Browser manifest must identify the real-time expedition")
    require(isinstance(build["source_revision"], str)
            and re.fullmatch(r"[0-9a-f]{40}", build["source_revision"]) is not None
            and type(build["dirty"]) is bool, "Invalid browser source revision or modified-worktree flag")
    require(isinstance(build["source_sha256"], str) and re.fullmatch(r"[0-9a-f]{64}", build["source_sha256"]) is not None,
            "Invalid browser runtime source fingerprint")
    payload = build["payload"]
    require(isinstance(payload, dict) and set(payload) == {"path", "bytes", "sha256"},
            "Invalid browser payload identity")
    require(isinstance(payload["sha256"], str) and re.fullmatch(r"[0-9a-f]{64}", payload["sha256"]) is not None
            and payload["path"] == f'game-{payload["sha256"][:12]}.pck',
            "Resource-pack filename must match its content hash")
    require(type(payload["bytes"]) is int and payload["bytes"] > 1024, "Invalid resource-pack byte count")
    resource = folder / payload["path"]
    require(resource.is_file() and not resource.is_symlink()
            and resource.stat().st_size == payload["bytes"] and digest(resource) == payload["sha256"],
            "Browser resource pack does not match its build identity")
    return build


def validate_output(folder: Path, template: Path) -> dict:
    build = read_build_info(folder)
    payload_name = build["payload"]["path"]
    required = {"index.html", payload_name, "build-info.json", "index.png", *RUNTIME_FILES, *SUPPORT_FILES}
    allowed = required | {".nojekyll"}
    actual = {path.name for path in folder.iterdir()}
    require(required <= actual, "Missing web output: " + ", ".join(sorted(required - actual)))
    require(actual <= allowed, "Unexpected/stale web output: " + ", ".join(sorted(actual - allowed)))
    for path in folder.iterdir():
        require(path.is_file() and not path.is_symlink(), f"Invalid web output file: {path.name}")
        require(path.name == ".nojekyll" or path.stat().st_size > 0, f"Empty web output: {path.name}")
    with (folder / payload_name).open("rb") as source:
        require(source.read(4) == b"GDPC" and (folder / payload_name).stat().st_size > 1024,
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
    config, _, _ = shell_configuration(html)
    require(isinstance(config, dict) and config.get("executable") == "index", "Wrong engine basename")
    require(config.get("mainPack") == payload_name and "index.pck" not in config.get("fileSizes", {}),
            "Shell must load its content-addressed pack; the fixed old pack path is forbidden")
    require(config.get("gdextensionLibs") == [] and not config.get("serviceWorker")
            and config.get("ensureCrossOriginIsolationHeaders") is False,
            "Unexpected extensions, PWA worker or cross-origin-isolation workaround")
    require(not re.search(r"\bGODOT_THREADS_ENABLED\s*=\s*true\b", html), "Threaded shell configuration")
    for name in (payload_name, "index.wasm"):
        require(config.get("fileSizes", {}).get(name) == (folder / name).stat().st_size,
                f"Shell file size is stale for {name}")
    parser = PageReferences()
    parser.feed(html)
    require(parser.metadata.get("game-revision") == [build["source_revision"]]
            and parser.metadata.get("game-source-dirty") == [str(build["dirty"]).lower()],
            "Shell revision differs from the shipped build manifest")
    label = build["source_revision"][:7] + (" · modified" if build["dirty"] else "")
    require(f'<span id="build-revision">{label}</span>' in html,
            "The exported launch page must show its actual build identity")
    for name in ("site.js", "site.css"):
        expected_reference = f"{name}?v={digest(folder / name)[:12]}"
        references_for_file = [value for value in parser.references if urlsplit(value).path == name]
        require(references_for_file == [expected_reference], f"Shell must use the current content fingerprint for {name}")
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
            "build_info": build, "official_runtime_bytes_match": True, "browser_playtest": False}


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
        identity = source_identity()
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
            stamp_build(staging, identity)
            report["build"] = validate_output(staging, template)
            require(source_identity() == identity, "Runtime source revision, content or worktree cleanliness changed during export; rebuild")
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
        report["source_revision"] = identity["source_revision"]
        report["source_worktree_dirty"] = identity["dirty"]
        report["source_sha256"] = identity["source_sha256"]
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
