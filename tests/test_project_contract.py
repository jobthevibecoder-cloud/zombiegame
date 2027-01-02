import json
import re
import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class ProjectContractTests(unittest.TestCase):
    def test_replaced_player_leaves_group_before_deferred_free(self):
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        self.assertIn('player.remove_from_group("player")\n\t\tplayer.queue_free()', main)

    def test_hud_uses_valid_viewport_size_api_with_explicit_types(self):
        hud = (ROOT / "scripts/hud.gd").read_text(encoding="utf-8")
        self.assertNotIn("get_viewport_rect()", hud)
        self.assertEqual(hud.count("var viewport_size: Vector2 = get_viewport().get_visible_rect().size"), 2)

    def test_project_uses_compatibility_renderer_and_main_scene(self):
        text = (ROOT / "project.godot").read_text(encoding="utf-8")
        self.assertIn('renderer/rendering_method="gl_compatibility"', text)
        self.assertIn('run/main_scene="res://scenes/main.tscn"', text)

    def test_narrative_database_counts(self):
        db = json.loads((ROOT / "data/mission_database.json").read_text(encoding="utf-8"))
        chars = json.loads((ROOT / "data/characters.json").read_text(encoding="utf-8"))
        self.assertEqual(len(db["main_missions"]), 8)
        self.assertEqual(len(db["side_missions"]), 8)
        self.assertEqual(len(db["dynamic_events"]), 12)
        self.assertEqual(len(chars["characters"]), 6)

    def test_mission_unlocks_and_event_hooks_resolve(self):
        db = json.loads((ROOT / "data/mission_database.json").read_text(encoding="utf-8"))
        mission_ids = {item["id"] for item in db["main_missions"] + db["side_missions"]}
        event_ids = {item["id"] for item in db["dynamic_events"]}
        for mission in db["main_missions"] + db["side_missions"]:
            for unlocked in mission.get("completion", {}).get("unlock_missions", []):
                self.assertIn(unlocked, mission_ids, f"{mission['id']} unlocks missing mission {unlocked}")
            for hook in mission.get("event_hooks", []):
                self.assertIn(hook, event_ids, f"{mission['id']} references missing event {hook}")

    def test_stable_ids_are_unique(self):
        db = json.loads((ROOT / "data/mission_database.json").read_text(encoding="utf-8"))
        ids = [x["id"] for key in ("main_missions", "side_missions", "dynamic_events") for x in db[key]]
        self.assertEqual(len(ids), len(set(ids)))
        chars = json.loads((ROOT / "data/characters.json").read_text(encoding="utf-8"))
        char_ids = [x["id"] for x in chars["characters"]]
        self.assertEqual(len(char_ids), len(set(char_ids)))

    def test_every_static_resource_path_exists(self):
        pattern = re.compile(r"res://([A-Za-z0-9_./-]+)")
        resources = set()
        for path in ROOT.rglob("*"):
            if path.is_file() and path.suffix.lower() in {".godot", ".tscn", ".gd"}:
                resources.update(pattern.findall(path.read_text(encoding="utf-8")))
        missing = sorted(item for item in resources if not (ROOT / item).is_file())
        self.assertEqual(missing, [])

    def test_quality_profiles_scale_camera_and_lighting_cost(self):
        world = (ROOT / "scripts/world_generator.gd").read_text(encoding="utf-8")
        self.assertIn("camera.far = 56.0 if quality_level == \"low\" else (74.0 if quality_level == \"balanced\" else 90.0)", world)
        self.assertIn("sun.shadow_enabled = quality_level != \"low\"", world)
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        self.assertIn("world.set_quality(quality_level)", main)

    def test_save_system_has_backup_rotation_and_version_migration(self):
        world_state = (ROOT / "autoload/world_state.gd").read_text(encoding="utf-8")
        self.assertIn("_backup_path", world_state)
        self.assertIn("_temp_path", world_state)
        self.assertIn("SAVE_VERSION := 3", world_state)
        self.assertIn("_migrate_save_data", world_state)
        self.assertIn("_read_save_data(_backup_path)", world_state)
        self.assertIn("DirAccess.rename_absolute", world_state)

    def test_windows_export_is_standalone_runtime_plus_external_pck(self):
        preset = (ROOT / "export_presets.cfg").read_text(encoding="utf-8")
        self.assertIn('name="Windows Desktop"', preset)
        self.assertIn('binary_format/embed_pck=false', preset)
        self.assertIn('export_path="build/windows/SIREN_ZERO.exe"', preset)
        self.assertTrue((ROOT / "tools/export_windows.ps1").is_file())
        self.assertTrue((ROOT / "tools/package_windows_release.ps1").is_file())

    def test_autopilot_bridge_is_debug_gated_and_non_cheating(self):
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        bridge = (ROOT / "qa/autopilot_bridge.gd").read_text(encoding="utf-8")
        self.assertIn('OS.is_debug_build()', main)
        self.assertIn('OS.get_cmdline_user_args().has("--qa")', main)
        self.assertIn('Input.parse_input_event(event)', bridge)
        self.assertIn('func get_snapshot()', bridge)
        self.assertIn('_screenshot_path', bridge)
        self.assertNotIn('MissionManager.choose_market(', bridge)
        self.assertNotIn('MissionManager._set_stage(', bridge)

    def test_smoke_scenario_is_well_formed(self):
        scenario = json.loads((ROOT / "scenarios/smoke_first_hour.json").read_text(encoding="utf-8"))
        self.assertEqual(scenario["scenario_id"], "smoke_first_hour")
        self.assertGreaterEqual(len(scenario["actions"]), 5)
        self.assertTrue(scenario["assertions"])
        self.assertIn("not reported as executed", scenario["note"])
        self.assertEqual(scenario["actions"][0]["seed"], 41027)

    def test_event_director_enforces_authored_eligibility_fields(self):
        director = (ROOT / "autoload/event_director.gd").read_text(encoding="utf-8")
        for required in (
            "cooldown_minutes", "max_per_save", "requires_flags", "excludes_flags",
            "time_window", "weather_any", "district_pool", "base_weight"
        ):
            with self.subTest(field=required):
                self.assertIn(required, director)
        state = (ROOT / "autoload/world_state.gd").read_text(encoding="utf-8")
        self.assertIn("world_elapsed_minutes", state)
        self.assertIn("last_occurrence_game_minutes", state)

    def test_every_event_response_has_an_authored_resolver_token(self):
        db = json.loads((ROOT / "data/mission_database.json").read_text(encoding="utf-8"))
        director = (ROOT / "autoload/event_director.gd").read_text(encoding="utf-8")
        for event in db["dynamic_events"]:
            with self.subTest(event=event["id"]):
                self.assertIn(f'"{event["id"]}"', director)
                for choice in event.get("player_responses", []):
                    self.assertIn(f'"{choice}"', director, f"{event['id']} choice {choice} has no resolver token")

    def test_event_trigger_sentinels_and_unlimited_caps_are_handled(self):
        director = (ROOT / "autoload/event_director.gd").read_text(encoding="utf-8")
        self.assertIn('weather_any.has("all")', director)
        self.assertIn('pool.has("all")', director)
        self.assertIn('pool.has("safehouse_districts")', director)
        self.assertIn('if max_per_save > 0 and occurrence_count >= max_per_save:', director)
        self.assertIn('if max_per_save > 0 and next_count >= max_per_save:', director)
        for trigger_token in (
            'noise_threshold', 'safehouse_power_condition', 'weather_transition',
            'safehouse_capacity_available', 'player_near_window'
        ):
            with self.subTest(trigger=trigger_token):
                self.assertIn(trigger_token, director)

    def test_weather_transitions_are_persisted_and_migrated(self):
        state = (ROOT / "autoload/world_state.gd").read_text(encoding="utf-8")
        self.assertIn('SAVE_VERSION := 3', state)
        self.assertIn('func set_weather_state(', state)
        self.assertIn('"last_weather_transition": last_weather_transition', state)
        self.assertIn('"weather_transition_at_minutes": weather_transition_at_minutes', state)
        self.assertIn('if from_version <= 2:', state)

    def test_qa_scenario_runner_plan_mode_validates_both_scenarios(self):
        runner = ROOT / "qa/run_scenario.py"
        for scenario_name in ("smoke_first_hour.json", "save_reload.json"):
            completed = subprocess.run(
                [sys.executable, str(runner), str(ROOT / "scenarios" / scenario_name), "--plan-only"],
                cwd=ROOT,
                capture_output=True,
                text=True,
                check=False,
            )
            with self.subTest(scenario=scenario_name):
                self.assertEqual(completed.returncode, 0, completed.stderr)
                self.assertIn("Plan only", completed.stdout)

    def test_qa_uses_an_isolated_save_directory(self):
        world_state = (ROOT / "autoload/world_state.gd").read_text(encoding="utf-8")
        bridge = (ROOT / "qa/autopilot_bridge.gd").read_text(encoding="utf-8")
        runner = (ROOT / "qa/run_scenario.py").read_text(encoding="utf-8")
        self.assertIn("_configure_qa_save_paths()", world_state)
        self.assertIn('begins_with("--qa-dir=")', world_state)
        self.assertIn('begins_with("--qa-dir=")', bridge)
        self.assertIn('f"--qa-dir={self.state_dir.resolve()}"', runner)
        self.assertIn('"reset_new_game"', bridge)

    def test_autopilot_documents_and_ci_are_present(self):
        for relative in (
            "AUTOPILOT_PLAN.md", "progress.md", "docs/AUTOPILOT_TEST_REPORT.md", "scenarios/save_reload.json",
            ".github/workflows/validate.yml", ".github/workflows/windows-release.yml", ".github/workflows/web-export.yml",
            "qa/autopilot_bridge.gd", "qa/run_scenario.py", "qa/browser_smoke.py", "tools/package_web_release.py"
        ):
            with self.subTest(path=relative):
                self.assertTrue((ROOT / relative).is_file())

    def test_cloud_windows_export_workflow_is_pinned_to_godot_48(self):
        workflow = (ROOT / ".github/workflows/windows-release.yml").read_text(encoding="utf-8")
        self.assertIn("windows-latest", workflow)
        self.assertIn("4.8-stable", workflow)
        self.assertIn("Godot_v4.8-stable_export_templates.tpz", workflow)
        self.assertIn("SHA512-SUMS.txt", workflow)
        self.assertIn("Get-FileHash $Asset.Path -Algorithm SHA512", workflow)
        self.assertIn("--headless --path . --quit-after 180", workflow)
        self.assertIn("SIREN_ZERO.exe", workflow)
        self.assertIn("SIREN_ZERO.pck", workflow)
        self.assertIn("actions/upload-artifact@v4", workflow)
        self.assertIn("softprops/action-gh-release@v2", workflow)

    def test_camera_uses_multi_ray_wall_clearance(self):
        player = (ROOT / "scripts/player_controller.gd").read_text(encoding="utf-8")
        self.assertIn("var ray_offsets := [", player)
        self.assertIn("Vector3(-0.22, 0.0, 0.0)", player)
        self.assertIn("Vector3(0.22, 0.0, 0.0)", player)
        self.assertIn("maxf(0.65, clearance)", player)
        self.assertIn("PhysicsRayQueryParameters3D.create(ray_origin, ray_end, 1, [get_rid()])", player)

    def test_damage_grace_and_player_hit_feedback_are_connected(self):
        player = (ROOT / "scripts/player_controller.gd").read_text(encoding="utf-8")
        main = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
        hud = (ROOT / "scripts/hud.gd").read_text(encoding="utf-8")
        self.assertIn("damage_grace_period: float = 0.45", player)
        self.assertIn("damage_taken.emit(applied_damage, health)", player)
        self.assertIn("player.damage_taken.connect(_on_player_damage_taken)", main)
        self.assertIn("func show_damage_feedback(amount: float, health_remaining: float)", hud)
        self.assertIn("UNDER ATTACK", hud)

    def test_current_map_has_invisible_world_perimeter_colliders(self):
        world = (ROOT / "scripts/world_generator.gd").read_text(encoding="utf-8")
        self.assertIn("func _build_world_bounds() -> void:", world)
        for edge in ("West", "East", "North", "South"):
            self.assertIn(f'"WorldBoundary{edge}"', world)
        self.assertIn('body.add_to_group("world_boundary")', world)
        for relative in (
            "tests/world_boundary_test.gd",
            "tests/world_boundary_test.tscn",
            "tests/camera_collision_test.gd",
            "tests/camera_collision_test.tscn",
            "tests/survival_feedback_test.gd",
            "tests/survival_feedback_test.tscn",
        ):
            with self.subTest(path=relative):
                self.assertTrue((ROOT / relative).is_file())

    def test_core_gameplay_systems_exist(self):
        paths = [
            "scripts/player_controller.gd", "scripts/infected.gd", "scripts/world_generator.gd",
            "scripts/hud.gd", "autoload/world_state.gd", "autoload/mission_manager.gd",
            "autoload/event_director.gd", "scenes/main.tscn", "scenes/player.tscn"
        ]
        for relative in paths:
            with self.subTest(path=relative):
                self.assertTrue((ROOT / relative).is_file())


if __name__ == "__main__":
    unittest.main()
