from __future__ import annotations

import importlib.util
import json
import struct
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FETCHER_PATH = ROOT / "tools" / "fetch_character_pilot.py"
SPEC = importlib.util.spec_from_file_location("siren_character_pilot_fetcher", FETCHER_PATH)
assert SPEC and SPEC.loader
FETCHER = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(FETCHER)


def make_glb(document: dict) -> bytes:
    payload = json.dumps(document, separators=(",", ":")).encode("utf-8")
    payload += b" " * ((4 - len(payload) % 4) % 4)
    chunk = struct.pack("<II", len(payload), 0x4E4F534A) + payload
    return struct.pack("<4sII", b"glTF", 2, 12 + len(chunk)) + chunk


class CharacterPilotAssetTests(unittest.TestCase):
    def test_source_and_required_attribution_are_pinned(self):
        self.assertEqual(FETCHER.ASSET_URL, "https://characters.vinish.dev/h1-base-bodies/man-short.glb")
        self.assertEqual(FETCHER.LICENSE, "CC BY 4.0")
        self.assertIn("vinish.dev", FETCHER.ATTRIBUTION)
        self.assertIn("CC BY 4.0", FETCHER.ATTRIBUTION)

    def test_glb_parser_checks_rig_animations_and_triangle_budget(self):
        document = {
            "asset": {"version": "2.0"},
            "skins": [{"joints": list(range(65))}],
            "animations": [{"name": name} for name in ("Idle", "Walk", "Run", "Wave")],
            "accessors": [{"count": 90000}],
            "meshes": [{"primitives": [{"mode": 4, "indices": 0}]}],
        }
        result = FETCHER.parse_glb_metadata(make_glb(document))
        self.assertEqual(result["gltf_version"], "2.0")
        self.assertEqual(result["joint_count"], 65)
        self.assertEqual(result["triangle_count"], 30000)
        self.assertEqual(set(result["animation_names"]), {"Idle", "Walk", "Run", "Wave"})

    def test_glb_parser_rejects_bad_magic(self):
        with self.assertRaisesRegex(ValueError, "GLB header"):
            FETCHER.parse_glb_metadata(b"not-a-glb-file" + bytes(6))

    def test_player_uses_rigged_pilot_when_present_and_keeps_procedural_fallback(self):
        player = (ROOT / "scripts" / "player_controller.gd").read_text(encoding="utf-8")
        self.assertIn('CHARACTER_PILOT_RELATIVE_PATH := "assets/characters/job_pilot.glb"', player)
        self.assertIn("ResourceLoader.exists(pilot_path)", player)
        self.assertIn('_animation_player.play("Idle")', player)
        self.assertIn("next_animation = \"Run\" if is_sprinting else \"Walk\"", player)
        self.assertIn("HUMAN_VISUAL.new()", player)

    def test_player_menu_exposes_required_asset_credit(self):
        hud = (ROOT / "scripts" / "hud.gd").read_text(encoding="utf-8")
        self.assertIn('CREDITS & LICENCES', hud)
        self.assertIn('func _show_credits()', hud)
        self.assertIn('“Base Bodies” by vinish.dev.', hud)
        self.assertIn('Creative Commons Attribution 4.0 International (CC BY 4.0)', hud)
        self.assertIn('https://creativecommons.org/licenses/by/4.0/', hud)

    def test_web_workflow_fetches_the_model_before_godot_import(self):
        workflow = (ROOT / ".github" / "workflows" / "web-export.yml").read_text(encoding="utf-8")
        fetch_position = workflow.index("python tools/fetch_character_pilot.py")
        import_position = workflow.index("Import project with Godot 4.8")
        self.assertLess(fetch_position, import_position)
        self.assertIn("qa/evidence/character_pilot_asset.json", workflow)


if __name__ == "__main__":
    unittest.main()
