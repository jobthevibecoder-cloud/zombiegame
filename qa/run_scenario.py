#!/usr/bin/env python3
"""Run Godot Autopilot scenarios through the game's debug input bridge.

This runner requires a real interactive Godot window. It never calls mission
completion helpers: it writes commands that the game converts into ordinary
InputEvents, then reads the bridge's telemetry and evidence files.
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import time
import uuid
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]


class ScenarioError(RuntimeError):
    pass


def read_json(path: Path) -> dict[str, Any]:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise ScenarioError(f"Could not read {path}: {exc}") from exc
    if not isinstance(value, dict):
        raise ScenarioError(f"Expected a JSON object in {path}")
    return value


def read_jsonl(path: Path) -> list[dict[str, Any]]:
    if not path.exists():
        return []
    rows: list[dict[str, Any]] = []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        try:
            row = json.loads(line)
        except json.JSONDecodeError:
            continue
        if isinstance(row, dict):
            rows.append(row)
    return rows


def plan_scenario(scenario: dict[str, Any]) -> None:
    print(f"Scenario: {scenario.get('scenario_id', 'unnamed')} — {scenario.get('title', '')}")
    if "phases" in scenario:
        for index, phase in enumerate(scenario.get("phases", []), start=1):
            print(f"  Phase {index}: {phase.get('name', 'unnamed')} (restart={bool(phase.get('requires_process_restart', False))})")
            for action in phase.get("actions", []):
                print(f"    - {action}")
    else:
        for action in scenario.get("actions", []):
            print(f"  - {action}")
    print(f"Persona: {scenario.get('persona', 'unspecified')}")
    print("Plan only: no Godot process was launched.")


class GodotScenarioRunner:
    def __init__(self, godot: str, scenario: dict[str, Any], evidence_dir: Path, timeout: float):
        self.godot = godot
        self.scenario = scenario
        self.evidence_dir = evidence_dir
        self.timeout = timeout
        self.started_at_utc = datetime.now(timezone.utc).isoformat()
        self.state_dir = evidence_dir / "state"
        self.command_file = evidence_dir / "state" / "command.json"
        self.telemetry_file = evidence_dir / "state" / "telemetry.json"
        self.log_file = evidence_dir / "state" / "autopilot.jsonl"
        self.screenshot_file = evidence_dir / "state" / "latest.png"
        self.process: subprocess.Popen[str] | None = None
        self.stdout_path = evidence_dir / "godot_stdout.log"
        self.stdout_handle = None
        self.snapshots: dict[str, dict[str, Any]] = {}
        self.baseline: dict[str, Any] | None = None
        self.phase_results: list[dict[str, Any]] = []

    def start(self) -> None:
        self.state_dir.mkdir(parents=True, exist_ok=True)
        started_count = sum(1 for row in read_jsonl(self.log_file) if row.get("type") == "bridge_started")
        self.stdout_handle = self.stdout_path.open("a", encoding="utf-8", errors="replace")
        command = [
            self.godot,
            "--path", str(ROOT),
            "--", "--qa", f"--qa-dir={self.state_dir.resolve()}"
        ]
        self.process = subprocess.Popen(
            command,
            cwd=ROOT,
            stdout=self.stdout_handle,
            stderr=subprocess.STDOUT,
            text=True,
        )
        deadline = time.monotonic() + self.timeout
        while time.monotonic() < deadline:
            self._ensure_running("waiting for QA bridge startup")
            current_started_count = sum(1 for row in read_jsonl(self.log_file) if row.get("type") == "bridge_started")
            if current_started_count > started_count:
                return
            time.sleep(0.1)
        raise ScenarioError(f"QA bridge did not start within {self.timeout:.1f}s; inspect {self.stdout_path}")

    def stop(self) -> None:
        if self.process and self.process.poll() is None:
            self.process.terminate()
            try:
                self.process.wait(timeout=8)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait(timeout=5)
        self.process = None
        if self.stdout_handle:
            self.stdout_handle.close()
            self.stdout_handle = None

    def _ensure_running(self, context: str) -> None:
        if self.process is None:
            raise ScenarioError(f"Godot is not running while {context}")
        code = self.process.poll()
        if code is not None:
            tail = self.stdout_path.read_text(encoding="utf-8", errors="replace")[-5000:]
            raise ScenarioError(f"Godot exited with code {code} while {context}. Output tail:\n{tail}")

    def send(self, command: dict[str, Any]) -> dict[str, Any]:
        self._ensure_running(f"sending {command.get('action', 'command')}")
        command_id = str(uuid.uuid4())
        payload = dict(command)
        payload["command_id"] = command_id
        temporary = self.command_file.with_suffix(".json.tmp")
        temporary.write_text(json.dumps(payload, ensure_ascii=False), encoding="utf-8")
        os.replace(temporary, self.command_file)
        deadline = time.monotonic() + self.timeout
        while time.monotonic() < deadline:
            self._ensure_running(f"waiting for command {command_id}")
            for row in read_jsonl(self.log_file):
                if row.get("type") == "command" and row.get("command_id") == command_id:
                    if self.telemetry_file.exists():
                        try:
                            row["telemetry"] = read_json(self.telemetry_file)
                        except ScenarioError:
                            pass
                    if row.get("result") in {"unknown_action", "ignored"}:
                        raise ScenarioError(f"Bridge did not execute command {payload}: {row.get('result')}")
                    return row
            time.sleep(0.08)
        raise ScenarioError(f"Timed out waiting for Autopilot acknowledgement: {payload}")

    def snapshot(self, name: str) -> dict[str, Any]:
        self.send({"action": "snapshot"})
        if not self.telemetry_file.exists():
            raise ScenarioError("Telemetry file was not created by the bridge")
        value = read_json(self.telemetry_file)
        self.snapshots[name] = value
        return value

    def run_action(self, action: dict[str, Any]) -> dict[str, Any] | None:
        action_type = str(action.get("type", "command"))
        if action_type == "command":
            command = {key: value for key, value in action.items() if key not in {"type", "name"}}
        elif action_type in {"key_down", "key_up", "mouse_move"}:
            command = {key: value for key, value in action.items() if key not in {"type", "duration_seconds", "name"}}
            command["action"] = action_type
        elif action_type == "capture":
            command = {"action": "capture"}
        elif action_type == "snapshot":
            command = {"action": "snapshot"}
        else:
            raise ScenarioError(f"Unsupported scenario action type: {action_type}")
        result = self.send(command)
        duration = float(action.get("duration_seconds", 0.0))
        if duration > 0:
            time.sleep(min(duration, 30.0))
            self._ensure_running(f"holding {action_type}")
        if action_type == "snapshot":
            return self.snapshot(str(action.get("name", f"snapshot_{len(self.snapshots) + 1}")))
        if action_type == "command" and str(action.get("action", "")) == "checkpoint":
            # Capture the post-checkpoint state before any player movement.
            self.baseline = self.snapshot("checkpoint_baseline")
        return result.get("telemetry")

    def execute_actions(self, actions: list[dict[str, Any]], phase_name: str) -> dict[str, Any]:
        for index, action in enumerate(actions, start=1):
            print(f"[{phase_name}] {index}/{len(actions)} {action.get('type', 'command')} {action.get('action', action.get('key', ''))}")
            self.run_action(action)
        return self.snapshot(f"{phase_name}_final")

    def evaluate_assertions(self, assertions: list[str], snapshot: dict[str, Any], previous: dict[str, Any] | None = None) -> list[dict[str, Any]]:
        outcomes: list[dict[str, Any]] = []
        for text in assertions:
            normalized = text.lower()
            passed = False
            detail = "unsupported assertion"
            if normalized == "game_active is true":
                passed = bool(snapshot.get("game_active", False))
                detail = f"game_active={snapshot.get('game_active')}"
            elif normalized == "current scene is the main game scene":
                passed = snapshot.get("scene") == "res://scenes/main.tscn"
                detail = f"scene={snapshot.get('scene')}"
            elif normalized == "player position changes after forward input":
                before = (self.baseline or {}).get("player", {}).get("position")
                after = snapshot.get("player", {}).get("position")
                passed = isinstance(before, list) and isinstance(after, list) and len(before) == 3 and len(after) == 3 and sum(abs(float(a) - float(b)) for a, b in zip(before, after)) > 0.2
                detail = f"before={before}, after={after}"
            elif normalized.startswith("mission id is "):
                expected = text.rsplit(" ", 1)[-1]
                observed = snapshot.get("mission", {}).get("id")
                passed = observed == expected
                detail = f"expected={expected}, observed={observed}"
            elif normalized == "save file exists after save command" or normalized == "save_exists is true":
                passed = bool(snapshot.get("save_exists", False))
                detail = f"save_exists={snapshot.get('save_exists')}"
            elif normalized == "mission id matches pre-exit snapshot":
                expected = (previous or {}).get("mission", {}).get("id")
                observed = snapshot.get("mission", {}).get("id")
                passed = expected == observed and expected is not None
                detail = f"expected={expected}, observed={observed}"
            elif normalized == "player position matches pre-exit snapshot":
                expected = (previous or {}).get("player", {}).get("position")
                observed = snapshot.get("player", {}).get("position")
                passed = expected == observed and expected is not None
                detail = f"expected={expected}, observed={observed}"
            elif normalized == "inventory matches pre-exit snapshot":
                expected = (previous or {}).get("inventory")
                observed = snapshot.get("inventory")
                passed = expected == observed and expected is not None
                detail = "inventory unchanged across restart" if passed else f"expected={expected}, observed={observed}"
            outcomes.append({"assertion": text, "passed": passed, "detail": detail})
        return outcomes

    def run(self) -> dict[str, Any]:
        if "phases" in self.scenario:
            previous_phase_snapshot: dict[str, Any] | None = None
            for phase in self.scenario.get("phases", []):
                if phase.get("requires_process_restart"):
                    self.stop()
                if self.process is None:
                    self.start()
                snapshot = self.execute_actions(phase.get("actions", []), str(phase.get("name", "phase")))
                assertions = self.evaluate_assertions(phase.get("expected", []), snapshot, previous_phase_snapshot)
                self.phase_results.append({"phase": phase.get("name"), "assertions": assertions})
                previous_phase_snapshot = snapshot
        else:
            self.start()
            snapshot = self.execute_actions(self.scenario.get("actions", []), str(self.scenario.get("scenario_id", "scenario")))
            assertions = self.evaluate_assertions(self.scenario.get("assertions", []), snapshot)
            self.phase_results.append({"phase": self.scenario.get("scenario_id"), "assertions": assertions})
            for cleanup in self.scenario.get("cleanup", []):
                if cleanup == "reset_new_game":
                    self.send({"action": "reset_new_game"})
        all_assertions = [item for phase in self.phase_results for item in phase["assertions"]]
        result = {
            "scenario_id": self.scenario.get("scenario_id"),
            "title": self.scenario.get("title"),
            "started_at_utc": self.started_at_utc,
            "finished_at_utc": datetime.now(timezone.utc).isoformat(),
            "godot": self.godot,
            "passed": all(item["passed"] for item in all_assertions),
            "assertions": all_assertions,
            "phases": self.phase_results,
            "evidence_directory": str(self.evidence_dir.resolve()),
            "screenshot_captured": self.screenshot_file.exists(),
        }
        (self.evidence_dir / "QA_RESULT.json").write_text(json.dumps(result, indent=2), encoding="utf-8")
        return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scenario", type=Path, help="Scenario JSON file")
    parser.add_argument("--godot", default="godot", help="Godot 4.8 executable or full path")
    parser.add_argument("--timeout", type=float, default=20.0, help="Bridge command timeout in seconds")
    parser.add_argument("--evidence-dir", type=Path, help="Where telemetry, screenshots and logs are stored")
    parser.add_argument("--plan-only", action="store_true", help="Validate and print scenario actions without launching Godot")
    args = parser.parse_args()
    scenario = read_json(args.scenario)
    if args.plan_only:
        plan_scenario(scenario)
        return 0
    godot = shutil.which(args.godot) or (args.godot if Path(args.godot).is_file() else None)
    if not godot:
        raise ScenarioError(f"Godot executable not found: {args.godot}")
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    evidence_dir = args.evidence_dir or (ROOT / "qa" / "runs" / f"{scenario.get('scenario_id', 'scenario')}_{stamp}")
    evidence_dir.mkdir(parents=True, exist_ok=True)
    runner = GodotScenarioRunner(str(godot), scenario, evidence_dir, args.timeout)
    try:
        result = runner.run()
    finally:
        runner.stop()
    print(json.dumps(result, indent=2))
    return 0 if result["passed"] else 2


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except ScenarioError as error:
        print(f"SCENARIO FAILED: {error}", file=sys.stderr)
        raise SystemExit(2)
