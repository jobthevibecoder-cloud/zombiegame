from __future__ import annotations

import importlib.util
import json
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PACKAGER_PATH = ROOT / "tools" / "package_web_release.py"
SPEC = importlib.util.spec_from_file_location("siren_web_packager", PACKAGER_PATH)
assert SPEC and SPEC.loader
PACKAGER = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PACKAGER)


class WebDistributionTests(unittest.TestCase):
    def test_web_export_is_single_threaded_and_itch_ready(self):
        config = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
        self.assertIn('name="Web"', config)
        self.assertIn('platform="Web"', config)
        self.assertIn('export_path="build/web/index.html"', config)
        self.assertIn('variant/thread_support=false', config)
        self.assertIn('html/canvas_resize_policy=2', config)
        self.assertIn('progressive_web_app/ensure_cross_origin_isolation_headers=false', config)
        self.assertIn('name="Web QA"', config)
        self.assertIn('custom_features="web,qa"', config)
        self.assertIn('export_path="build/web-qa/index.html"', config)

    def test_touch_controls_use_player_public_input_routes(self):
        hud = (ROOT / "scripts" / "hud.gd").read_text(encoding="utf-8")
        player = (ROOT / "scripts" / "player_controller.gd").read_text(encoding="utf-8")
        main = (ROOT / "scripts" / "main.gd").read_text(encoding="utf-8")
        for token in (
            "touch_move_changed", "touch_look_changed", "touch_attack_requested",
            "touch_interact_requested", "touch_sprint_changed", "touch_pause_requested",
            "touch_journal_requested", "touch_supply_requested", "_apply_responsive_layout"
        ):
            with self.subTest(token=token):
                self.assertIn(token, hud)
        for token in ("set_touch_move", "apply_touch_look", "perform_interaction", "perform_attack", "set_touch_sprint"):
            with self.subTest(token=token):
                self.assertIn(f"func {token}(", player)
        self.assertIn("hud.touch_move_changed.connect(_on_touch_move_changed)", main)
        self.assertIn('if OS.has_feature("web"):', main)
        self.assertIn("get_viewport().scaling_3d_scale = render_scale", main)
        qa_bridge = (ROOT / "qa" / "autopilot_bridge.gd").read_text(encoding="utf-8")
        self.assertIn('sirenZeroQACommand', qa_bridge)
        self.assertIn('sirenZeroQASnapshot', qa_bridge)
        self.assertIn('js_bridge.create_callback', qa_bridge)

    def test_qa_bridge_normalizes_directory_before_static_creation(self):
        bridge = (ROOT / "qa" / "autopilot_bridge.gd").read_text(encoding="utf-8")
        world_state = (ROOT / "autoload" / "world_state.gd").read_text(encoding="utf-8")
        self.assertIn("ProjectSettings.globalize_path(_qa_directory)", bridge)
        self.assertIn("DirAccess.make_dir_recursive_absolute(absolute_qa_directory)", bridge)
        self.assertNotIn("DirAccess.make_dir_recursive(", bridge)
        self.assertIn("ProjectSettings.globalize_path(qa_directory)", world_state)
        self.assertIn("DirAccess.make_dir_recursive_absolute(absolute_qa_directory)", world_state)

    def test_web_export_and_browser_qa_files_exist(self):
        for path in (
            ".github/workflows/web-export.yml",
            "tools/package_web_release.py",
            "qa/browser_smoke.py",
            "qa/visual_review_checklist.md",
            "docs/WEB_PERFORMANCE.md",
        ):
            with self.subTest(path=path):
                self.assertTrue((ROOT / path).is_file())
        workflow = (ROOT / ".github/workflows/web-export.yml").read_text(encoding="utf-8")
        for token in (
            "4.8-stable", "Godot_v4.8-stable_export_templates.tpz", "web_nothreads_release.zip",
            "--export-release Web build/web/index.html", "package_web_release.py",
            "qa/browser_smoke.py --web-dir build/web-qa --gameplay",
            "qa/browser_smoke.py --web-dir build/web --evidence-prefix web_release",
            "--export-debug \"Web QA\" build/web-qa/index.html", "actions/upload-artifact@v4",
            "if: always()"
        ):
            with self.subTest(token=token):
                self.assertIn(token, workflow)
        self.assertIn("web_qa_desktop_restored_after_reload.png", workflow)
        browser_smoke = (ROOT / "qa" / "browser_smoke.py").read_text(encoding="utf-8")
        for token in ("mobile_camera_yaw_delta", "Input.dispatchTouchEvent", "movement_delta", "sirenZeroQACommand"):
            with self.subTest(browser_token=token):
                self.assertIn(token, browser_smoke)

    def test_browser_qa_checks_save_persistence_across_reload(self):
        browser_smoke = (ROOT / "qa" / "browser_smoke.py").read_text(encoding="utf-8")
        for token in (
            'page.reload(wait_until="load"',
            "save_persisted_after_browser_reload",
            "continue_game",
            "restored_position_delta",
        ):
            with self.subTest(token=token):
                self.assertIn(token, browser_smoke)

    def test_web_packager_writes_index_at_zip_root_and_checksum(self):
        with tempfile.TemporaryDirectory() as temp:
            temp_path = Path(temp)
            web_dir = temp_path / "web"
            dist_dir = temp_path / "dist"
            web_dir.mkdir()
            (web_dir / "index.html").write_text("<!doctype html><canvas></canvas>", encoding="utf-8")
            (web_dir / "index.wasm").write_bytes(b"wasm-placeholder")
            (web_dir / "index.pck").write_bytes(b"pck-placeholder")

            old = (PACKAGER.WEB_DIR, PACKAGER.DIST_DIR, PACKAGER.ZIP_PATH, PACKAGER.SHA_PATH)
            try:
                PACKAGER.WEB_DIR = web_dir
                PACKAGER.DIST_DIR = dist_dir
                PACKAGER.ZIP_PATH = dist_dir / "siren-test.zip"
                PACKAGER.SHA_PATH = dist_dir / "siren-test.zip.sha256"
                count, total, digest = PACKAGER.package()
                self.assertEqual(count, 3)
                self.assertEqual(total, sum(p.stat().st_size for p in web_dir.iterdir()))
                self.assertEqual(len(digest), 64)
                with zipfile.ZipFile(PACKAGER.ZIP_PATH) as archive:
                    self.assertIn("index.html", archive.namelist())
                    self.assertIn("index.wasm", archive.namelist())
                self.assertIn(digest, PACKAGER.SHA_PATH.read_text(encoding="utf-8"))
            finally:
                PACKAGER.WEB_DIR, PACKAGER.DIST_DIR, PACKAGER.ZIP_PATH, PACKAGER.SHA_PATH = old

    def test_web_packager_rejects_missing_index(self):
        with tempfile.TemporaryDirectory() as temp:
            temp_path = Path(temp)
            web_dir = temp_path / "web"
            dist_dir = temp_path / "dist"
            web_dir.mkdir()
            (web_dir / "game.wasm").write_bytes(b"wasm")
            old = (PACKAGER.WEB_DIR, PACKAGER.DIST_DIR, PACKAGER.ZIP_PATH, PACKAGER.SHA_PATH)
            try:
                PACKAGER.WEB_DIR = web_dir
                PACKAGER.DIST_DIR = dist_dir
                PACKAGER.ZIP_PATH = dist_dir / "out.zip"
                PACKAGER.SHA_PATH = dist_dir / "out.zip.sha256"
                with self.assertRaises(FileNotFoundError):
                    PACKAGER.package()
            finally:
                PACKAGER.WEB_DIR, PACKAGER.DIST_DIR, PACKAGER.ZIP_PATH, PACKAGER.SHA_PATH = old

    def test_web_packager_enforces_file_count_limit(self):
        with tempfile.TemporaryDirectory() as temp:
            temp_path = Path(temp)
            web_dir = temp_path / "web"
            dist_dir = temp_path / "dist"
            web_dir.mkdir()
            (web_dir / "index.html").write_text("ok", encoding="utf-8")
            (web_dir / "asset.bin").write_bytes(b"x")
            old = (PACKAGER.WEB_DIR, PACKAGER.DIST_DIR, PACKAGER.ZIP_PATH, PACKAGER.SHA_PATH, PACKAGER.MAX_FILES)
            try:
                PACKAGER.WEB_DIR = web_dir
                PACKAGER.DIST_DIR = dist_dir
                PACKAGER.ZIP_PATH = dist_dir / "out.zip"
                PACKAGER.SHA_PATH = dist_dir / "out.zip.sha256"
                PACKAGER.MAX_FILES = 1
                with self.assertRaises(ValueError):
                    PACKAGER.package()
            finally:
                (PACKAGER.WEB_DIR, PACKAGER.DIST_DIR, PACKAGER.ZIP_PATH,
                 PACKAGER.SHA_PATH, PACKAGER.MAX_FILES) = old


if __name__ == "__main__":
    unittest.main()
