# Changelog

## 0.5.2-web-hotfix — 2027-01-01

- Fixed the Godot 4.8 HUD parser error reported during the user's editor import. `CanvasLayer` does not expose `get_viewport_rect()`; both touch-input and responsive-layout code now read `get_viewport().get_visible_rect().size` and explicitly type the result as `Vector2`.
- Added a regression test that rejects the invalid API and checks both corrected call sites.
- Re-ran source validation: 8 static groups; 28 Python unit/contract tests; 84 pytest subtests passed.
- Godot GDScript parsing/import has not been rerun in this workspace because the Godot executable is unavailable here. The user's next editor import is the required engine-level verification.

## 0.5.1-web-dev — 2027-01-01

- Corrected QA bridge directory creation for the default `user://` location and custom relative/absolute paths.
- Normalized Autopilot save paths before directory creation and persisted them as absolute paths for test isolation.
- Added a regression test for Godot 4.8 `DirAccess.make_dir_recursive_absolute()` usage.
- Extended the browser QA flow to reload the game page, verify IndexedDB-backed save presence, use Continue, and compare the restored mission/player position.
- Latest source checks: 8 static validation groups; 27 unit/contract tests; 84 pytest subtests; 3 workflow YAML files parse.
- Godot import/export and browser gameplay remain unverified until the cloud workflow runs.

## 0.5.0-web-dev — 2027-01-01

- Changed the first player-facing release target from Windows desktop to a browser-playable HTML5 build for itch.io.
- Kept Godot 4.8 stable, GDScript and the Compatibility renderer.
- Added a single-threaded Web export preset with adaptive canvas resizing, mobile viewport metadata and no cross-origin-isolation dependency.
- Added a separate debug Web QA preset with a `qa` feature tag; the QA bridge is excluded from release builds.
- Added responsive compact layouts for HUD, menus, dialogue, pause and settings screens.
- Added touch movement stick, touch drag camera look, attack, interact, sprint, quick supplies, pause and field-journal controls.
- Fixed touch movement coordinate conversion from screen coordinates to the joystick's local canvas coordinates.
- Kept mouse capture disabled on touch devices so mobile/browser pointer interaction is not hidden.
- Added a browser-first Low quality default and 3D render scaling to preserve the same scene/content across hardware tiers.
- Added an itch.io HTML5 ZIP packager with `index.html` at the ZIP root, SHA-256 file, and upload-limit checks.
- Added a cloud workflow that verifies pinned Godot 4.8 editor and export-template archives against the official SHA-512 manifest, imports the project, creates release and QA Web exports, runs browser tests and uploads evidence.
- Added a debug-only JavaScript QA bridge for browser input injection and game-state snapshots.
- Expanded Playwright browser tests to cover release startup, debug fresh start, desktop movement via ordinary input events, save creation, mobile startup and virtual-joystick movement.
- Added desktop/mobile screenshot evidence capture and a user-facing visual-review card.
- Added a Web performance strategy and changed the production roadmap to web-first.
- Python/static suite at this milestone: 8 validation groups; 25 unit/contract tests; 75 pytest subtests.
- No Godot import, Web export, browser run or actual device benchmark was claimed at this milestone.

## 0.4.0-dev — 2027-01-01
- Applied Godot Autopilot as the project operating workflow and expanded the event/save/QA implementation.
- Corrected event eligibility semantics: `max_per_save: 0` means unlimited, and `all` weather/district sentinels are recognized.
- Added safehouse district resolution, power/capacity checks, noise-threshold checks, time-bounded weather-transition checks, and nearby-window event markers.
- Loud player actions accelerate the event scheduler so a short-lived noise trigger is not routinely missed by the ambient-event timer.
- Added persistent weather-transition state and schema-3 save migration.
- Made event flavour variation use the seeded event RNG for reproducible QA runs.
- Expanded Python contract coverage to all 12 event IDs and their authored response tokens.
- Added a Python Autopilot scenario runner with command acknowledgements, telemetry snapshots, screenshot collection, assertion evaluation and restart support.
- Isolated QA saves in each scenario evidence folder so cleanup cannot touch normal player saves.
- Added runner plan-mode checks for smoke and save/reload scenarios.
- Added a GitHub-hosted Windows x64 export workflow pinned to Godot 4.8 stable; it remains a later optional distribution target.

## 0.3.0-dev — 2027-01-01
- Added Godot Autopilot project plan and persistent `progress.md`.
- Added debug-only QA bridge for command input, state telemetry, screenshots and JSONL logs.
- Added a first-hour smoke scenario contract.
- Added Windows Desktop export preset and fail-fast PowerShell export script.
- Added GitHub Actions workflow for Python validation and Godot 4.8 headless import.
- Expanded QA report to distinguish verified, partially verified and not-tested areas.

## 0.2.0 — 2027-01-01
- Added the Kijani Ward playable-slice foundation, narrative data, player/infected prototypes, missions, dynamic event director, save-state foundations and performance profiles.
