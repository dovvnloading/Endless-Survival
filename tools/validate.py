#!/usr/bin/env python3
"""Validate content, deterministic behavior, CPU budget and a runnable data pack.

These are machine gates. They do not approve artwork, measure GPU performance,
or certify a Windows/Linux executable export. Python 3.10+; no dependencies.
"""

from __future__ import annotations

import argparse
import hashlib
import itertools
import json
import math
from pathlib import Path
import re
import struct
import sys

from bootstrap import ROOT, ValidationError, cached_engine, check_version, digest, run_engine


def require(condition: bool, message: str) -> None:
    if not condition:
        raise ValidationError(message)


def vector(value: object, label: str) -> list[float]:
    require(isinstance(value, list) and len(value) == 3, f"{label}: expected a 3D vector")
    require(all(type(item) in (int, float) and math.isfinite(item) for item in value),
            f"{label}: non-finite or non-numeric coordinate")
    return value


def inside_project(relative: str) -> Path:
    require(isinstance(relative, str) and bool(relative), "Asset path is missing")
    candidate = (ROOT / relative).resolve()
    require(candidate.is_relative_to(ROOT) and not Path(relative).is_absolute(),
            f"Asset path escapes project: {relative}")
    return candidate


def identity() -> list[list[float]]:
    return [[float(row == column) for column in range(4)] for row in range(4)]


def multiply(left: list[list[float]], right: list[list[float]]) -> list[list[float]]:
    return [[sum(left[row][k] * right[k][column] for k in range(4))
             for column in range(4)] for row in range(4)]


def node_matrix(node: dict) -> list[list[float]]:
    if "matrix" in node:
        values = node["matrix"]
        require(len(values) == 16, "glTF matrix requires 16 values")
        return [[values[column * 4 + row] for column in range(4)] for row in range(4)]
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    rotation = [[1 - 2*y*y - 2*z*z, 2*x*y - 2*z*w, 2*x*z + 2*y*w, 0],
                [2*x*y + 2*z*w, 1 - 2*x*x - 2*z*z, 2*y*z - 2*x*w, 0],
                [2*x*z - 2*y*w, 2*y*z + 2*x*w, 1 - 2*x*x - 2*y*y, 0],
                [0, 0, 0, 1]]
    scale = node.get("scale", [1, 1, 1])
    translation = node.get("translation", [0, 0, 0])
    for row in range(3):
        for column in range(3):
            rotation[row][column] *= scale[column]
        rotation[row][3] = translation[row]
    return rotation


def inspect_glb(path: Path) -> dict:
    raw = path.read_bytes()
    require(len(raw) >= 20, f"Truncated GLB: {path.name}")
    magic, version, length = struct.unpack_from("<4sII", raw)
    require(magic == b"glTF" and version == 2 and length == len(raw), f"Invalid GLB header: {path.name}")
    json_length, chunk_type = struct.unpack_from("<II", raw, 12)
    require(chunk_type == 0x4E4F534A and 20 + json_length <= len(raw), f"Invalid GLB JSON chunk: {path.name}")
    document = json.loads(raw[20:20 + json_length])
    binary_offset = 20 + json_length
    require(binary_offset + 8 <= len(raw), f"Missing GLB binary chunk: {path.name}")
    binary_length, binary_type = struct.unpack_from("<II", raw, binary_offset)
    require(binary_type == 0x004E4942 and binary_offset + 8 + binary_length <= len(raw), f"Invalid GLB binary data: {path.name}")
    binary = memoryview(raw)[binary_offset + 8:binary_offset + 8 + binary_length]
    derived_images = {}
    for image in document.get("images", []):
        require("uri" not in image and "bufferView" in image and image.get("mimeType") == "image/png",
                f"Foundation textures must be embedded PNGs: {path.name}")
        require(re.fullmatch(r"[A-Za-z0-9_.-]+", image.get("name", "")) is not None,
                f"Unsupported embedded texture name: {path.name}")
        view = document["bufferViews"][image["bufferView"]]
        start = view.get("byteOffset", 0)
        end = start + view["byteLength"]
        require(0 <= start < end <= len(binary), f"Embedded texture exceeds GLB: {path.name}")
        derived_images[f"{path.stem}_{image['name']}.png"] = hashlib.sha256(binary[start:end]).hexdigest()
    minimum = [math.inf] * 3
    maximum = [-math.inf] * 3
    triangles = 0
    vertices = 0
    used_materials: set[int] = set()
    nodes = document.get("nodes", [])
    seen: set[int] = set()

    def visit(index: int, parent: list[list[float]]) -> None:
        nonlocal triangles, vertices
        require(index not in seen, f"Repeated/cyclic glTF scene node: {path.name}")
        seen.add(index)
        node = nodes[index]
        transform = multiply(parent, node_matrix(node))
        if "mesh" in node:
            for primitive in document["meshes"][node["mesh"]]["primitives"]:
                require(primitive.get("mode", 4) == 4, f"Non-triangle primitive: {path.name}")
                accessor = document["accessors"][primitive["attributes"]["POSITION"]]
                require(accessor["type"] == "VEC3" and accessor["componentType"] == 5126
                        and "sparse" not in accessor, f"Unsupported position accessor: {path.name}")
                require(accessor["count"] > 0, f"Empty mesh: {path.name}")
                view = document["bufferViews"][accessor["bufferView"]]
                offset = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
                stride = view.get("byteStride", 12)
                require(stride >= 12 and offset + (accessor["count"] - 1) * stride + 12 <= len(binary),
                        f"Position data exceeds GLB: {path.name}")
                for vertex_index in range(accessor["count"]):
                    position = struct.unpack_from("<3f", binary, offset + vertex_index * stride)
                    for axis in range(3):
                        component = sum(transform[axis][k] * position[k] for k in range(3)) + transform[axis][3]
                        require(math.isfinite(component), f"Non-finite geometry: {path.name}")
                        minimum[axis] = min(minimum[axis], component)
                        maximum[axis] = max(maximum[axis], component)
                count = document["accessors"][primitive["indices"]]["count"] if "indices" in primitive else accessor["count"]
                require(count % 3 == 0, f"Malformed triangle count: {path.name}")
                triangles += count // 3
                vertices += accessor["count"]
                require("material" in primitive, f"Unassigned material: {path.name}")
                used_materials.add(primitive["material"])
        for child in node.get("children", []):
            visit(child, transform)

    scene = document["scenes"][document.get("scene", 0)]
    for root in scene.get("nodes", []):
        visit(root, identity())
    materials = document.get("materials", [])
    for index in used_materials:
        material = materials[index]
        require(bool(material.get("name")) and "pbrMetallicRoughness" in material,
                f"Named PBR material required: {path.name}")
        pbr = material["pbrMetallicRoughness"]
        for field in ("metallicFactor", "roughnessFactor"):
            value = pbr.get(field, 1.0)
            require(type(value) in (int, float) and math.isfinite(value) and 0 <= value <= 1,
                    f"Invalid {field}: {path.name}")
    return {"triangles": triangles, "exported_vertices": vertices,
            "materials": sorted(materials[index]["name"] for index in used_materials),
            "bounds_min_m": minimum, "bounds_max_m": maximum, "derived_images": derived_images}


def validate_assets() -> dict:
    manifest = json.loads((ROOT / "assets/manifest.json").read_text(encoding="utf-8"))
    require(manifest.get("schema_version") == 1, "Unsupported asset manifest schema")
    require(manifest.get("units") == "meters" and bool(manifest.get("provenance")), "Asset units/provenance missing")
    require(bool(manifest.get("assets")) and bool(manifest.get("textures")), "Assets or textures are missing")
    require(inside_project(manifest.get("generator")).is_file(), "Asset generator source is missing")
    ids: set[str] = set()
    paths: set[str] = set()
    results = []
    derived_images = {}
    total_bytes = 0
    for item in itertools.chain(manifest["assets"], manifest["textures"]):
        path = inside_project(item["path"])
        require(item["path"] not in paths, f"Duplicate asset path: {item['path']}")
        paths.add(item["path"])
        require(path.is_file(), f"Missing asset: {item['path']}")
        require(re.fullmatch(r"[0-9a-f]{64}", item.get("sha256", "")) is not None, f"Invalid digest: {item['path']}")
        require(path.stat().st_size == item.get("bytes") and item["bytes"] > 0, f"Byte count mismatch: {item['path']}")
        require(digest(path) == item["sha256"], f"SHA256 mismatch: {item['path']}")
        total_bytes += item["bytes"]
        if path.suffix == ".png":
            with path.open("rb") as source:
                header = source.read(24)
            require(header[:8] == b"\x89PNG\r\n\x1a\n" and header[12:16] == b"IHDR", f"Invalid PNG: {item['path']}")
            width, height = struct.unpack_from(">II", header, 16)
            require(16 <= width <= 8192 and 16 <= height <= 8192, f"Invalid texture dimensions: {item['path']}")
            continue
        require(path.suffix == ".glb", f"Unsupported manifest asset: {item['path']}")
        require(isinstance(item.get("id"), str) and item["id"] not in ids, f"Duplicate/missing asset id: {item['path']}")
        ids.add(item["id"])
        lower = vector(item.get("bounds_min_m"), item["id"])
        upper = vector(item.get("bounds_max_m"), item["id"])
        require(all(0 < upper[i] - lower[i] < 100 for i in range(3)), f"Implausible bounds: {item['id']}")
        require(type(item.get("triangles")) is int and 0 < item["triangles"] <= 100000,
                f"Triangle count exceeds foundation sanity limit: {item['id']}")
        require(type(item.get("vertices")) is int and item["vertices"] > 0, f"Vertex count missing: {item['id']}")
        materials = item.get("materials")
        require(isinstance(materials, list) and all(isinstance(name, str) and name for name in materials),
                f"Material names required: {item['id']}")
        require(0 < item.get("material_count", 0) <= 12 and item["material_count"] == len(set(materials)),
                f"Material count mismatch/budget exceeded: {item['id']}")
        require(bool(item.get("quality_status")) and bool(item.get("notes")), f"Quality status/notes missing: {item['id']}")
        measured = inspect_glb(path)
        derived_images.update(measured.pop("derived_images"))
        require(measured["triangles"] == item["triangles"], f"GLB/manifest triangle mismatch: {item['id']}")
        require(measured["materials"] == sorted(materials), f"GLB/manifest material mismatch: {item['id']}")
        # The source generator transforms each object's local bounding box;
        # rotated irregular geometry need not touch every face of that envelope.
        # Require containment, and retain tighter measured vertex bounds below.
        require(all(measured["bounds_min_m"][i] >= lower[i] - 0.025
                    and measured["bounds_max_m"][i] <= upper[i] + 0.025 for i in range(3)),
                f"GLB geometry escapes manifest bounds: {item['id']}")
        results.append({"id": item["id"], "quality_status": item["quality_status"], **measured})
    # New runtime assets must not bypass provenance by staying off the manifest.
    runtime_files = {str(path.relative_to(ROOT)).replace("\\", "/")
                     for directory, extension in ((ROOT / "assets/models", "*.glb"),
                                                  (ROOT / "assets/textures", "*.png"))
                     for path in directory.rglob(extension)}
    require(runtime_files == paths, "Runtime model/texture files and manifest do not match")
    # Godot's default GLB importer extracts embedded images beside the model.
    # They are reproducible import outputs, not additional authored assets.
    # If present, they must match the embedded bytes exactly.
    extracted = list((ROOT / "assets/models").glob("*.png"))
    for path in extracted:
        require(path.name in derived_images and digest(path) == derived_images[path.name],
                f"Unrecognized or modified importer-derived texture: {path.name}")
    return {"models": len(results), "textures": len(manifest["textures"]),
            "total_bytes": total_bytes, "total_triangles": sum(item["triangles"] for item in results),
            "verified_importer_textures": len(extracted), "visual_approval": False, "assets": results}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, help="Exact-version Standard editor; defaults to bootstrap's cache.")
    parser.add_argument("--assets-only", action="store_true", help="Only check asset integrity; this is not full validation.")
    options = parser.parse_args()
    reports = ROOT / "reports/local"
    reports.mkdir(parents=True, exist_ok=True)
    report = {"status": "failed", "visual_approval": False, "gpu_performance_measured": False,
              "native_executable_export_tested": False, "mode": "assets-only" if options.assets_only else "full"}
    try:
        assets = validate_assets()
        report["assets"] = assets
        (reports / "asset-validation.json").write_text(json.dumps(assets, indent=2) + "\n", encoding="utf-8")
        print(f"[pass] Asset integrity: {assets['models']} models, {assets['textures']} textures, {assets['total_triangles']} triangles")
        if not options.assets_only:
            engine = options.godot.resolve() if options.godot else cached_engine()
            report["engine"] = check_version(engine, reports / "engine-version.log")
            common = ["--headless", "--path", str(ROOT), "--log-file", str(reports / "engine.log")]
            run_engine(engine, [*common, "--editor", "--import"], "Resource import and parse", reports / "import.log")
            output = run_engine(engine, [*common, "--script", "tests/test_runner.gd"],
                                "Deterministic regression suite", reports / "tests.log")
            summary = re.search(r"SIMULATION TESTS: (\d+) checks, 0 failures", output)
            require(summary is not None and int(summary.group(1)) > 0, "Test suite did not report completed passing checks")
            report["regression_checks"] = int(summary.group(1))
            expedition_suites = [
                ("expedition", "tests/expedition_tests.gd", "EXPEDITION TESTS", []),
                ("expedition_clock", "tests/expedition_clock_tests.gd", "EXPEDITION CLOCK", []),
                ("expedition_fieldwork", "tests/expedition_fieldwork_tests.gd", "EXPEDITION FIELDWORK", []),
                ("expedition_atlas", "tests/expedition_atlas_tests.gd", "EXPEDITION ATLAS", []),
                ("expedition_camera_volumes", "tests/expedition_camera_volume_tests.gd", "EXPEDITION CAMERA VOLUMES", []),
                ("expedition_terrain_seams", "tests/expedition_terrain_seam_tests.gd", "EXPEDITION TERRAIN SEAMS", []),
                ("expedition_scenery", "tests/expedition_scenery_tests.gd", "EXPEDITION SCENERY", []),
                ("expedition_journey", "tests/expedition_journey.gd", "EXPEDITION JOURNEY", []),
                ("expedition_environment", "tests/expedition_environment_tests.gd", "EXPEDITION ENVIRONMENT", []),
                ("expedition_integration", "tests/expedition_integration.gd", "EXPEDITION INTEGRATION", ["--", "--integration-test"]),
            ]
            for name, script, prefix, extra in expedition_suites:
                expedition_output = run_engine(engine, [*common, "--script", script, *extra],
                                               name.replace("_", " ").title(), reports / f"{name}.log")
                result = re.search(re.escape(prefix) + r": (\d+) checks, 0 failures", expedition_output)
                require(result is not None and int(result.group(1)) > 0,
                        f"{name} did not report completed passing checks")
                report[name] = {"checks": int(result.group(1)), "status": "passed", "rendered": False}
            first_week_path = reports / "first-week.json"
            first_week_path.unlink(missing_ok=True)
            week_output = run_engine(engine, [*common, "--script", "tests/first_week.gd", "--",
                                              "--output=reports/local/first-week.json"],
                                     "Seven-day provisioning and save continuation", reports / "first-week.log")
            week_summary = re.search(r"FIRST-WEEK TESTS: (\d+) checks, 0 failures", week_output)
            require(week_summary is not None and int(week_summary.group(1)) > 0,
                    "First-week scenario did not report completed passing checks")
            first_week = json.loads(first_week_path.read_text(encoding="utf-8"))
            require(first_week["status"] == "passed" and not first_week["failures"],
                    "First-week scenario reported failed invariants")
            successes = [item for item in first_week["scenarios"] if item["repair_policy"]]
            counterfactuals = [item for item in first_week["scenarios"] if not item["repair_policy"]]
            require(len(successes) == 2 and all(item["outcome"] == "survived"
                    and item["elapsed_minutes"] >= first_week["target_minutes"]
                    and item["continuation_commands"] >= 20 for item in successes),
                    "Both first-week policies must survive and verify substantial saved continuation")
            require(len(counterfactuals) == 1
                    and counterfactuals[0]["outcome"] == "expected_provision_failure"
                    and counterfactuals[0]["elapsed_minutes"] < first_week["target_minutes"],
                    "Neglecting the repair must demonstrate finite-water failure")
            report["first_week"] = {
                "report": "reports/local/first-week.json", "checks": int(week_summary.group(1)),
                "target_minutes": first_week["target_minutes"], "successful_policies": len(successes),
                "counterfactual_policies": len(counterfactuals),
                "human_playtest": False, "m1_quality_approval": False,
                "scenarios": [{key: item[key] for key in ("name", "outcome", "elapsed_minutes",
                               "commands", "maintenance_commands", "continuation_commands")}
                              for item in first_week["scenarios"]],
            }
            benchmark_path = reports / "simulation-benchmark.json"
            benchmark_path.unlink(missing_ok=True)
            run_engine(engine, [*common, "--script", "tests/benchmark.gd", "--",
                                "--output=reports/local/simulation-benchmark.json"],
                       "Simulation CPU benchmark", reports / "benchmark.log")
            benchmark = json.loads(benchmark_path.read_text(encoding="utf-8"))
            require(benchmark["commands"] == 1000 and benchmark["accepted"] == 1000,
                    "Benchmark did not complete 1000 accepted commands")
            require(math.isfinite(benchmark["dispatch_p95_ms"]) and 0 <= benchmark["dispatch_p95_ms"] < 8,
                    "Simulation p95 dispatch exceeded the 8ms CPU budget")
            report["benchmark"] = benchmark
            pack = ROOT / "build/EndlessSurvival.pck"
            pack.parent.mkdir(parents=True, exist_ok=True)
            pack.unlink(missing_ok=True)
            run_engine(engine, [*common, "--export-pack", "Linux", str(pack)],
                       "Linux resource-pack export", reports / "export.log")
            require(pack.is_file() and pack.stat().st_size > 1024, "Export did not produce a nonempty data pack")
            with pack.open("rb") as source:
                require(source.read(4) == b"GDPC", "Export is not a Godot data pack")
            # An empty resource root prevents missing packed content from being
            # silently satisfied by files in the source checkout.
            smoke_root = ROOT / "build/pack-smoke"
            smoke_root.mkdir(parents=True, exist_ok=True)
            require(not any(smoke_root.iterdir()), "build/pack-smoke must be empty for isolated pack validation")
            run_engine(engine, ["--headless", "--path", str(smoke_root), "--log-file", str(reports / "pack-engine.log"),
                                "--main-pack", str(pack), "--quit-after", "3"],
                       "Packed scene headless smoke", reports / "pack-smoke.log")
            report["pack"] = {"path": "build/EndlessSurvival.pck", "bytes": pack.stat().st_size,
                              "sha256": digest(pack), "headless_startup_passed": True, "isolated_resource_root": True}
        report["status"] = "passed"
        print("VALIDATION PASSED" + (" (asset integrity only)" if options.assets_only else ""))
        print("Visual quality, GPU frame time and native platform exports remain separate review gates.")
        return 0
    except (OSError, ValueError, KeyError, IndexError, TypeError, struct.error, ValidationError) as error:
        report["error"] = str(error)
        print(f"VALIDATION FAILED: {error}", file=sys.stderr)
        return 1
    finally:
        (reports / "validation.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    raise SystemExit(main())
