# SIREN ZERO — Autopilot QA Report

**Build:** 0.5.2-web-hotfix
**Date:** 2027-01-01
**Engine target:** Godot 4.8 stable
**Renderer:** Compatibility / GL Compatibility
**Target delivery:** Single-threaded HTML5 for itch.io
**Report discipline:** Python/static checks are not described as Godot runtime or browser gameplay tests.

## Environment observed

- Current build workspace: Linux container, Python 3.13.5, approximately 5.8 GiB memory visible to the container.
- Godot executable: not installed (`godot` and `godot4` commands unavailable).
- Godot export templates: unavailable.
- Outbound GitHub download access: unavailable from this workspace.
- Playwright Python package is present; no exported game directory exists to launch in Chromium.
- Target PC from prior user report: HP EliteBook 840 G4, Core i7-7600U, 8 GB RAM, Intel integrated graphics, 256 GB SSD, Windows 11. It was not connected or benchmarked during this run.
- User reports an earlier Web test allowed movement and the scenes looked nice. This is user-provided qualitative feedback about that earlier build; it is not evidence for the current source revision.

## Verified in this source workspace

| Check | Result | Evidence |
|---|---|---|
| Main scene and Compatibility renderer configuration | PASS | Static validator |
| Narrative records: 8 main / 8 side / 12 events / 6 characters | PASS | JSON contract tests |
| Unique mission/event/character IDs and graph references | PASS | Python tests |
| Static `res://` references resolve | PASS: 17 unique paths | Static validator |
| Required scenes/autoloads/gameplay/QA scripts exist | PASS | Static validator |
| Web export preset: adaptive, single-threaded, no COI headers | PASS | Static validator/tests |
| Separate debug Web QA preset exists | PASS | Static validator/tests |
| Responsive HUD and touch input code contracts | PASS | Python tests |
| HUD viewport-size API regression | PASS | Python regression test; Godot parser confirmation pending |
| JavaScript QA bridge is debug-only by build gate | PARTIAL | Source inspection; no Godot parse/run yet |
| itch.io packager: root index, checksum and limit checks | PASS | Python packager unit tests using fixture files |
| Python static validation | PASS: 8 groups | `python tools/validate_project.py` |
| Python unit/contract suite | PASS: 28 tests | `python -m unittest discover -s tests -v` |
| Pytest suite | PASS: 28 tests / 84 subtests | `pytest -q` |
| Python source compilation | PASS | `python -m py_compile ...` |
| GitHub Actions YAML syntax | PASS: 3 workflows | PyYAML parse |

## Defects found and fixed during this review

- **HUD viewport size (user-reported Godot parse error):** `CanvasLayer` was calling the nonexistent `get_viewport_rect()` method. Both sites now use `get_viewport().get_visible_rect().size` with explicit `Vector2` typing. Static regression test passes; the user's next engine import must confirm parser recovery.
- **QA bridge directory setup:** the default `user://` QA path used `DirAccess.make_dir_recursive()` as if it were a static method. Godot 4.8 documents that `make_dir_recursive()` is an instance method, while `make_dir_recursive_absolute()` is static. Both the bridge and world-state QA path setup now normalize the directory to an absolute path and use the documented static method. A regression test asserts this contract. This is a source-level correction; Godot parsing and runtime execution remain outstanding.

## Partially verified / source present but not executed

- Responsive desktop/mobile HUD, touch movement, touch look, action controls and mouse capture handling are implemented in GDScript. They have not been parsed or exercised by Godot.
- Web export preset and the cloud workflow are present. The workflow is designed to verify Godot 4.8 editor and export-template archives against the official SHA-512 manifest, import the project, build both release and QA Web exports, run Chromium tests and upload an itch.io ZIP plus screenshots. The workflow itself has not run.
- The debug Web QA bridge uses Godot's JavaScriptBridge through the engine singleton, stores callbacks, dispatches normal input events and publishes approved state to the browser. It is source-inspected but not Godot-parsed or executed.
- Playwright browser tests are written to verify release startup; fresh QA start; player movement via W key; save creation; save persistence across a browser reload; Continue restoring the saved mission and player position; mobile joystick movement; mobile camera look; and desktop/mobile screenshot capture. No actual exported build exists to run these assertions.
- User visual review card is complete. The user has not been asked to review the current revision because there is no verified exported build or screenshot set yet.

## Not tested

- Godot 4.8 editor import, GDScript parser, resource import and startup.
- Release Web export and debug Web QA export.
- Chromium desktop/mobile canvas load, JavaScript errors and browser input tests.
- Actual touch input on a phone/tablet browser.
- Actual game visual composition, lighting, materials, UI placement, animations, clipping, pop-in, camera comfort or mobile readability in the current revision.
- Main/side mission progression, infected AI, melee/collision, interaction, event resolution and survival balance through runtime input.
- Save/load after browser refresh or process restart.
- FPS/frame-time distribution, download-to-interactive time, memory, stutters, crashes, long-session stability or battery/thermal impact on real devices.
- Itch.io upload/embedding and browser compatibility outside Chromium.
- GitHub push and itch.io page creation.

## Current defects / risks

| ID | Severity | Item | Status |
|---|---|---|---|
| QA-001 | Blocker for release | No Godot import or Web export evidence available in this workspace | Open / environment blocker |
| QA-002 | Major | Touch layout, joystick coordinate conversion and browser pointer behaviour need actual runtime/device tests | Source implemented / unverified |
| QA-003 | Major | Infected use direct steering rather than navigation meshes; occlusion and indoor movement may fail | Open |
| QA-004 | Major | Only first three main mission flows are implemented in gameplay | Open / planned scope |
| QA-005 | Major | No final rigged character animation or authored audio | Open / planned scope |
| QA-006 | Blocker for publication | Dedicated GitHub repository and itch.io page are not created | Open / access/publishing step |
| QA-007 | Major | Weather-transition event requires a weather simulation/transition caller; current project initializes clear weather only | Open / future system dependency |
| QA-008 | Major | Web save persistence across refresh and browser storage eviction behaviour have not been tested | Open |

## Regression plan

1. Run `python tools/validate_project.py` (8 static groups).
2. Run `python -m unittest discover -s tests -v` (28 tests) and `pytest -q` (28 tests / 84 subtests).
3. Run Godot 4.8 headless import: `godot --headless --editor --path . --quit`.
4. Export release Web: `godot --headless --path . --export-release Web build/web/index.html`.
5. Export debug Web QA: `godot --headless --path . --export-debug "Web QA" build/web-qa/index.html`.
6. Run browser gameplay QA on debug Web build; inspect desktop/mobile screenshots and JSON telemetry.
7. Run release Web startup tests; verify the QA bridge is absent from release build.
8. Test mission progression, combat/interactions, event choices, save/refresh/reload and pause/menu paths.
9. Run on a named low-end desktop and at least one real mobile browser; record FPS/frame time, memory, load time and stability.
10. Fix defects and rerun the failing scenario plus full regression suite.

## Release gate

This remains a **source prototype / Web-first vertical-slice candidate**, not a verified player release. Do not upload to itch.io as a finished game until Godot import, both exports, browser gameplay, touch controls, visual review, save/load and target-device performance tests are recorded. The user is only responsible for the visual-review card; technical QA remains with the development workflow.
