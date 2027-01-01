#!/usr/bin/env python3
"""Static integrity checks for the SIREN ZERO Godot project.

This does not parse GDScript or replace a Godot editor/runtime test.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RES_RE = re.compile(r"res://([A-Za-z0-9_./-]+)")


def load_json(relative: str) -> dict:
    path = ROOT / relative
    with path.open("r", encoding="utf-8") as handle:
        value = json.load(handle)
    if not isinstance(value, dict):
        raise AssertionError(f"{relative} must contain a JSON object")
    return value


def validate() -> list[str]:
    checks: list[str] = []
    project = ROOT / "project.godot"
    assert project.exists(), "project.godot missing"
    project_text = project.read_text(encoding="utf-8")
    assert 'run/main_scene="res://scenes/main.tscn"' in project_text, "main scene not configured"
    assert 'renderer/rendering_method="gl_compatibility"' in project_text, "Compatibility renderer not enabled"
    checks.append("project settings: main scene and Compatibility renderer")

    mission_db = load_json("data/mission_database.json")
    character_db = load_json("data/characters.json")
    assert len(mission_db.get("main_missions", [])) == 8, "expected 8 main missions"
    assert len(mission_db.get("side_missions", [])) == 8, "expected 8 side missions"
    assert len(mission_db.get("dynamic_events", [])) == 12, "expected 12 dynamic events"
    assert len(character_db.get("characters", [])) == 6, "expected 6 principal characters"

    ids: list[str] = []
    for collection in ("main_missions", "side_missions", "dynamic_events"):
        for item in mission_db[collection]:
            item_id = item.get("id")
            assert isinstance(item_id, str) and item_id, f"missing ID in {collection}"
            ids.append(item_id)
    assert len(ids) == len(set(ids)), "duplicate mission/event IDs"

    mission_ids = {item["id"] for item in mission_db["main_missions"] + mission_db["side_missions"]}
    event_ids = {item["id"] for item in mission_db["dynamic_events"]}
    for mission in mission_db["main_missions"] + mission_db["side_missions"]:
        for unlocked in mission.get("completion", {}).get("unlock_missions", []):
            assert unlocked in mission_ids, f"{mission['id']} unlocks missing mission {unlocked}"
        for hook in mission.get("event_hooks", []):
            assert hook in event_ids, f"{mission['id']} references missing event {hook}"
    checks.append("narrative graph: mission unlocks and event hooks resolve")

    char_ids = [x.get("id") for x in character_db["characters"]]
    assert all(isinstance(x, str) and x for x in char_ids), "missing character ID"
    assert len(char_ids) == len(set(char_ids)), "duplicate character IDs"
    checks.append("narrative data: 8 main, 8 side, 12 dynamic events, 6 characters; unique IDs")

    expected_files = [
        "scenes/main.tscn", "scenes/player.tscn",
        "autoload/world_state.gd", "autoload/game_data.gd",
        "autoload/mission_manager.gd", "autoload/event_director.gd",
        "scripts/main.gd", "scripts/hud.gd", "scripts/player_controller.gd",
        "scripts/world_generator.gd", "scripts/interactable.gd",
        "scripts/pickup.gd", "scripts/infected.gd", "qa/autopilot_bridge.gd", "qa/run_scenario.py",
    ]
    for relative in expected_files:
        assert (ROOT / relative).is_file(), f"required project file missing: {relative}"
    checks.append("required scenes, autoloads, gameplay scripts and QA bridge are present")

    export_preset = ROOT / "export_presets.cfg"
    assert export_preset.is_file(), "Windows export preset missing"
    export_text = export_preset.read_text(encoding="utf-8")
    assert 'name="Windows Desktop"' in export_text, "Windows Desktop preset missing"
    assert 'name="Web"' in export_text, "Web export preset missing"
    assert 'name="Web QA"' in export_text, "debug Web QA preset missing"
    assert 'custom_features="web,qa"' in export_text, "Web QA custom feature missing"
    assert 'platform="Web"' in export_text, "Web platform preset missing"
    assert 'export_path="build/web/index.html"' in export_text, "Web entry point must be index.html"
    assert "variant/thread_support=false" in export_text, "Web export should remain single-threaded for itch compatibility"
    assert "html/canvas_resize_policy=2" in export_text, "Web canvas should use adaptive resize"
    assert "progressive_web_app/ensure_cross_origin_isolation_headers=false" in export_text, "Web export should not require cross-origin isolation"
    assert "binary_format/embed_pck=false" in export_text, "expected external PCK export"
    assert (ROOT / "tools/export_windows.ps1").is_file(), "Windows export script missing"
    assert (ROOT / "tools/package_windows_release.ps1").is_file(), "Windows release packaging script missing"
    scenario = load_json("scenarios/smoke_first_hour.json")
    assert scenario.get("scenario_id") == "smoke_first_hour", "smoke scenario ID mismatch"
    assert scenario.get("actions"), "smoke scenario has no actions"
    assert (ROOT / "AUTOPILOT_PLAN.md").is_file(), "Autopilot plan missing"
    assert (ROOT / "progress.md").is_file(), "progress tracker missing"
    assert (ROOT / ".github/workflows/validate.yml").is_file(), "CI workflow missing"
    web_workflow = (ROOT / ".github/workflows/web-export.yml").read_text(encoding="utf-8")
    for token in ("4.8-stable", "web_nothreads_release.zip", "web_nothreads_debug.zip", "--export-release Web build/web/index.html", "--export-debug \"Web QA\" build/web-qa/index.html", "package_web_release.py", "browser_smoke.py --web-dir build/web-qa --gameplay"):
        assert token in web_workflow, f"Web export workflow missing {token}"
    touch_text = (ROOT / "scripts/hud.gd").read_text(encoding="utf-8")
    for token in ("touch_move_changed", "touch_look_changed", "touch_attack_requested", "touch_interact_requested", "touch_sprint_changed", "touch_pause_requested", "touch_journal_requested", "touch_supply_requested"):
        assert token in touch_text, f"Responsive touch control missing {token}"
    main_text = (ROOT / "scripts/main.gd").read_text(encoding="utf-8")
    assert 'if OS.has_feature("web"):' in main_text, "Web builds should start on Low profile"
    assert "scaling_3d_scale = render_scale" in main_text, "quality profiles should scale 3D rendering resolution"
    release_workflow = (ROOT / ".github/workflows/windows-release.yml").read_text(encoding="utf-8")
    for token in ("windows-latest", "4.8-stable", "Godot_v4.8-stable_export_templates.tpz", "SIREN_ZERO.exe", "SIREN_ZERO.pck", "actions/upload-artifact@v4"):
        assert token in release_workflow, f"Windows cloud export workflow missing {token}"
    director_text = (ROOT / "autoload/event_director.gd").read_text(encoding="utf-8")
    for field in ("cooldown_minutes", "max_per_save", "requires_flags", "excludes_flags", "time_window", "weather_any", "district_pool", "base_weight", "func _resolve_event_choice"):
        assert field in director_text, f"event director does not reference {field}"
    for event_number in range(1, 13):
        assert f"EV{event_number:02d}_" in director_text, f"event outcome resolver missing EV{event_number:02d}"
    for event in mission_db["dynamic_events"]:
        assert f'"{event["id"]}"' in director_text, f"event resolver missing {event['id']}"
        for choice in event.get("player_responses", []):
            assert f'"{choice}"' in director_text, f"event response resolver missing {event['id']} / {choice}"
    assert 'weather_any.has("all")' in director_text, "weather all-token must be supported"
    assert 'pool.has("safehouse_districts")' in director_text, "safehouse district token must be supported"
    assert 'if max_per_save > 0 and occurrence_count >= max_per_save:' in director_text, "zero event cap must mean unlimited"
    quality_text = (ROOT / "scripts/world_generator.gd").read_text(encoding="utf-8")
    assert "camera.far = 56.0 if quality_level == \"low\" else (74.0 if quality_level == \"balanced\" else 90.0)" in quality_text, "quality profile camera distances missing"
    save_text = (ROOT / "autoload/world_state.gd").read_text(encoding="utf-8")
    for token in ("BACKUP_PATH", "TEMP_PATH", "SAVE_VERSION := 3", "_migrate_save_data", "DirAccess.rename_absolute"):
        assert token in save_text, f"save safety/migration feature missing: {token}"
    world_state_text = (ROOT / "autoload/world_state.gd").read_text(encoding="utf-8")
    assert "_configure_qa_save_paths()" in world_state_text, "QA save isolation missing"
    assert 'begins_with("--qa-dir=")' in world_state_text, "QA save directory argument missing"
    assert 'begins_with("--qa-dir=")' in (ROOT / "qa/autopilot_bridge.gd").read_text(encoding="utf-8"), "QA bridge directory argument missing"
    checks.append("release presets, scenario runner, isolated QA saves, scalable graphics, event eligibility, resilient saves and Autopilot CI workflows")
    checks.append("Web export preset, touch input contracts, responsive HUD and itch.io packager")

    resources: set[str] = set()
    for path in ROOT.rglob("*"):
        if path.is_file() and path.suffix.lower() in {".godot", ".tscn", ".gd"}:
            try:
                content = path.read_text(encoding="utf-8")
            except UnicodeDecodeError:
                continue
            resources.update(RES_RE.findall(content))
    missing = sorted(resource for resource in resources if not (ROOT / resource).is_file())
    assert not missing, "broken res:// references: " + ", ".join(missing)
    checks.append(f"resource references: {len(resources)} unique res:// paths resolve")

    for script_path in (ROOT / "autoload").glob("*.gd"):
        assert script_path.read_text(encoding="utf-8").strip().endswith(":") is False, f"suspicious trailing colon in {script_path.name}"
    checks.append("basic script-file sanity checks")
    return checks


def main() -> int:
    try:
        checks = validate()
    except Exception as exc:  # Report one clear failure to CI and local users.
        print(f"VALIDATION FAILED: {exc}", file=sys.stderr)
        return 1
    for check in checks:
        print(f"[PASS] {check}")
    print(f"\nStatic validation passed: {len(checks)} checks.")
    print("NOTE: GDScript parsing, Godot import, Web export, browser gameplay and device performance still require the Godot 4.8 runtime and exported build.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
