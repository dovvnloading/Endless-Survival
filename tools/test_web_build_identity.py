#!/usr/bin/env python3
"""Regression checks for stale or mixed browser release artifacts.

Small synthetic packs/runtime files exercise release identity and validation;
these are not engine exports or browser-play evidence.
"""
from __future__ import annotations

import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import zipfile

import export_web
from bootstrap import ROOT, ValidationError


class BrowserBuildIdentityTests(unittest.TestCase):
    def setUp(self) -> None:
        (ROOT / "build").mkdir(exist_ok=True)
        self.temporary = tempfile.TemporaryDirectory(prefix=".identity-test-", dir=ROOT / "build")
        self.addCleanup(self.temporary.cleanup)
        self.base = Path(self.temporary.name)
        self.folder = self.base / "export"
        self.folder.mkdir()
        self.template = self.base / "synthetic-template.zip"
        self.revision = "a" * 40
        with zipfile.ZipFile(self.template, "w") as archive:
            for output_name, member_name in export_web.RUNTIME_FILES.items():
                data = b"\x00asm\x01\x00\x00\x00fixture" if output_name.endswith(".wasm") else b"/* synthetic test runtime */"
                archive.writestr(member_name, data)
                (self.folder / output_name).write_bytes(data)
        for name, source in export_web.SUPPORT_FILES.items():
            shutil.copyfile(source, self.folder / name)
        (self.folder / "index.pck").write_bytes(b"GDPC" + b"synthetic pack" * 100)
        (self.folder / "index.png").write_bytes(b"synthetic icon")
        (self.folder / ".nojekyll").write_text("", encoding="utf-8")
        config = {"executable": "index", "gdextensionLibs": [],
                  "ensureCrossOriginIsolationHeaders": False,
                  "fileSizes": {"index.pck": (self.folder / "index.pck").stat().st_size,
                                "index.wasm": (self.folder / "index.wasm").stat().st_size}}
        html = ('<!doctype html><html><head><meta name="game-revision" content="development">'
                '<link href="site.css" rel="stylesheet"></head><body><canvas id="canvas"></canvas>'
                '<span id="build-revision"></span><script src="index.js"></script>'
                f'<script>const GODOT_CONFIG = {json.dumps(config)};</script>'
                '<script src="site.js"></script></body></html>')
        (self.folder / "index.html").write_text(html, encoding="utf-8")

    def stamp(self, dirty: bool = False) -> dict:
        return export_web.stamp_build(self.folder, {"source_revision": self.revision, "dirty": dirty,
                                                  "source_sha256": "c" * 64})

    def validate(self) -> dict:
        return export_web.validate_output(self.folder, self.template)

    def replace_config(self, **updates: object) -> None:
        path = self.folder / "index.html"
        html = path.read_text(encoding="utf-8")
        config, start, end = export_web.shell_configuration(html)
        config.update(updates)
        path.write_text(html[:start] + json.dumps(config) + html[end:], encoding="utf-8")

    def test_clean_release_binds_source_shell_and_actual_pack(self) -> None:
        build = self.stamp()
        accepted = self.validate()
        self.assertEqual(accepted["build_info"], build)
        self.assertEqual(accepted["configuration"]["mainPack"], build["payload"]["path"])
        self.assertFalse((self.folder / "index.pck").exists())
        self.assertNotIn("index.pck", accepted["configuration"]["fileSizes"])
        self.assertEqual(export_web.read_build_info(self.folder)["source_revision"], self.revision)

    def test_modified_source_is_explicit_in_visible_and_machine_identity(self) -> None:
        self.stamp(dirty=True)
        self.assertTrue(self.validate()["build_info"]["dirty"])
        self.assertIn("aaaaaaa · modified", (self.folder / "index.html").read_text(encoding="utf-8"))

    def test_changed_payload_bytes_fail_even_when_size_is_unchanged(self) -> None:
        build = self.stamp()
        payload = self.folder / build["payload"]["path"]
        content = payload.read_bytes()
        payload.write_bytes(content[:-1] + b"!")
        with self.assertRaisesRegex(ValidationError, "does not match its build identity"):
            self.validate()

    def test_changed_pack_content_produces_a_different_cache_key(self) -> None:
        before = export_web.digest(self.folder / "index.pck")
        with (self.folder / "index.pck").open("ab") as output:
            output.write(b"changed world content")
        build = self.stamp()
        self.assertNotEqual(build["payload"]["path"], f"game-{before[:12]}.pck")
        self.validate()

    def test_fixed_old_pack_cannot_remain_in_the_release(self) -> None:
        self.stamp()
        (self.folder / "index.pck").write_bytes(b"old command game")
        with self.assertRaisesRegex(ValidationError, "Unexpected/stale web output"):
            self.validate()

    def test_shell_cannot_load_the_old_fixed_pack(self) -> None:
        self.stamp()
        self.replace_config(mainPack="index.pck")
        with self.assertRaisesRegex(ValidationError, "content-addressed pack"):
            self.validate()

    def test_shell_revision_cannot_disagree_with_manifest(self) -> None:
        self.stamp()
        path = self.folder / "index.html"
        path.write_text(path.read_text(encoding="utf-8").replace(self.revision, "b" * 40), encoding="utf-8")
        with self.assertRaisesRegex(ValidationError, "revision differs"):
            self.validate()

    def test_shell_payload_size_cannot_be_stale(self) -> None:
        build = self.stamp()
        self.replace_config(fileSizes={build["payload"]["path"]: 1, "index.wasm": 1})
        with self.assertRaisesRegex(ValidationError, "file size is stale"):
            self.validate()

    def test_shell_cannot_reuse_an_old_ui_asset_cache_key(self) -> None:
        self.stamp()
        path = self.folder / "index.html"
        original = path.read_text(encoding="utf-8")
        for name in ("site.js", "site.css"):
            with self.subTest(asset=name):
                current = f"{name}?v={export_web.digest(self.folder / name)[:12]}"
                path.write_text(original.replace(current, f"{name}?v=outdated"), encoding="utf-8")
                with self.assertRaisesRegex(ValidationError, "current content fingerprint"):
                    self.validate()

    def test_two_different_dirty_runtime_trees_have_distinct_identities(self) -> None:
        checkout = self.base / "source"
        (checkout / "src").mkdir(parents=True)
        script = checkout / "src/expedition_main.gd"
        script.write_text("first runtime", encoding="utf-8")

        def git_fixture(arguments, **kwargs):
            output = {"rev-parse": self.revision + "\n", "status": " M src/expedition_main.gd\n",
                      "ls-files": "src/expedition_main.gd\0"}[arguments[1]]
            return subprocess.CompletedProcess(arguments, 0, stdout=output, stderr="")

        with patch.object(export_web, "ROOT", checkout), patch.object(export_web.subprocess, "run", git_fixture):
            before = export_web.source_identity()
            script.write_text("second runtime", encoding="utf-8")
            after = export_web.source_identity()
            script.unlink()
            removed = export_web.source_identity()
        self.assertEqual(before["source_revision"], after["source_revision"])
        self.assertTrue(before["dirty"] and after["dirty"])
        self.assertNotEqual(before["source_sha256"], after["source_sha256"])
        self.assertNotEqual(after["source_sha256"], removed["source_sha256"])

    def test_legacy_or_unsafe_manifest_cannot_claim_a_current_release(self) -> None:
        build = self.stamp()
        manifest = self.folder / "build-info.json"
        for change in ({"runtime_mode": "turns"}, {"dirty": "false"},
                       {"source_revision": "development"}, {"source_sha256": "unknown"},
                       {"payload": {**build["payload"], "path": "../index.pck"}}):
            with self.subTest(change=change):
                manifest.write_text(json.dumps({**build, **change}), encoding="utf-8")
                with self.assertRaises(ValidationError):
                    self.validate()

    def test_export_contract_rejects_historical_main_script(self) -> None:
        checkout = self.base / "source"
        (checkout / "scenes").mkdir(parents=True)
        for name in ("project.godot", "export_presets.cfg"):
            shutil.copyfile(ROOT / name, checkout / name)
        scene = (ROOT / "scenes/main.tscn").read_text(encoding="utf-8")
        (checkout / "scenes/main.tscn").write_text(scene.replace("src/expedition_main.gd", "src/main.gd"), encoding="utf-8")
        with patch.object(export_web, "ROOT", checkout):
            with self.assertRaisesRegex(ValidationError, "real-time expedition root"):
                export_web.preset_contract()


if __name__ == "__main__":
    unittest.main(verbosity=2)
