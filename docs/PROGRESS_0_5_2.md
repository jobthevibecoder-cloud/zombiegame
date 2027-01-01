# SIREN ZERO — Progress

**Current version:** 0.5.2-web-hotfix
**Last updated:** 2027-01-01
**Current milestone:** Web-first vertical slice / Autopilot browser QA foundation
**Engine target:** Godot 4.8 stable, GDScript, Compatibility renderer
**First player-facing platform:** HTML5 Web build for itch.io

## Latest hotfix — 0.5.2-web-hotfix

The user imported 0.5.1 into Godot 4.8 and reported parse errors at `scripts/hud.gd` lines 423 and 435: `get_viewport_rect()` is not defined on the `CanvasLayer` script, leading to inferred-type errors for `viewport_size`, `width`, and `height`. Fixed both call sites to use `get_viewport().get_visible_rect().size` with an explicit `Vector2` annotation. Added a regression test. Source validation passes: 8 groups; 28 unittest cases; 28 pytest tests / 84 subtests. Godot parser confirmation is still pending from the next editor import.

## Current state

SIREN ZERO is an original Godot 4.8 3D zombie-survival vertical slice set in Mawimbi. Its source includes the Kijani Ward starter district, player/infected prototypes, first three playable mission flows, narrative and character data, dynamic-event system, save-state foundations, responsive HUD, mobile touch controls, three graphics profiles and a debug-only Autopilot bridge.

The product target has changed to **browser first**. The intended player experience is a web page hosted on itch.io, with no Godot installation, and with low-end PCs and mobile browsers treated as first-class targets. Standalone Windows is a later optional distribution format. Only the first district is in scope for the initial web playtest; this is not yet the complete seven-district open-world game.

User-reported visual feedback from an earlier web-game test: movement worked and the scenes looked nice. This is useful creative feedback about that tested build, not a runtime verification of the current Godot source revision.

## Decisions

- Keep the game original; do not reproduce protected film characters, scenes, dialogue or assets.
- Use Godot 4.8 stable / GDScript / Compatibility renderer.
- Ship HTML5 first through itch.io; use a single-threaded Web export and keep `index.html` at the ZIP root.
- Prioritize responsive desktop and touch layouts, with mobile landscape as the primary gameplay orientation and portrait as a supported compact layout where feasible.
- Preserve visual quality with art direction, readable silhouettes, composition and scalable rendering cost rather than removing game content.
- Start Web builds on Low quality; offer Low / Balanced / High profiles without changing mission logic.
- Keep the editor, asset processing and Web export work off the user's low-spec laptop where possible.
- The user is the visual reviewer. Give them specific scene/build review tasks only when an exported review build and evidence are ready. Development/QA owns code, browser input scenarios, console errors, save tests and performance telemetry.
- Follow the user-provided Godot Autopilot skill: report verified, partially verified and not tested separately.

## Completed in source

- [x] Inspected the existing project, narrative data, export setup and current tests before changing it.
- [x] Read the user-provided `godot-autopilot-skill.md` and adopted its evidence-led workflow.
- [x] Preserved the Compatibility renderer and all current story/gameplay source.
- [x] Added a single-threaded Godot Web export preset using adaptive canvas resizing and no cross-origin-isolation requirement.
- [x] Added a separate debug-only Web QA preset with a `qa` feature tag; it is not used in the itch release package.
- [x] Added responsive HUD/menu/dialogue layout for compact and mobile viewports.
- [x] Added virtual movement stick, touch camera drag, attack/interact/sprint, quick supplies, pause and field-journal controls.
- [x] Corrected touch-stick screen-to-local coordinate conversion and kept the mouse pointer visible on touch devices.
- [x] Added browser-first startup Low profile and adjustable 3D resolution scaling.
- [x] Added itch.io HTML5 ZIP packaging with `index.html` at the root, SHA-256 output, file-count/path/size guards.
- [x] Added SHA-512 verified Godot 4.8 Web export workflow, release export and separate debug QA export.
- [x] Added a debug-only JavaScript browser QA bridge using normal Godot input events and state telemetry; disabled in release builds.
- [x] Corrected QA bridge and isolated-save directory creation to normalize `user://`, relative and absolute paths before using Godot 4.8 static directory creation.
- [x] Added Playwright desktop/mobile startup checks, desktop movement-input verification, mobile joystick-drag verification, save-exists check, browser reload/Continue persistence scenario, restored position assertion and screenshot evidence capture.
- [x] Added human-only visual review instructions; the user is not asked to inspect code or logs.
- [x] Added web performance strategy, Web-first roadmap and install/test guidance.
- [x] Added source validation for Web preset, responsive/touch input, QA bridge, cloud Web workflow and itch packaging.
- [x] Current source tests: 8 static validation groups, 27 Python tests and 84 pytest subtests.
- [x] All three GitHub Actions YAML files parse successfully with PyYAML.

## In progress / remaining

- [ ] Run Godot 4.8 headless editor import and resolve all script/scene parse errors.
- [ ] Run the cloud Web build workflow; verify both release and debug Web exports.
- [ ] Run Playwright browser startup and actual input tests on Chromium/SwiftShader; inspect screenshots.
- [ ] Verify the mobile virtual joystick, look drag, action controls and responsive HUD in an actual mobile browser/device.
- [ ] Exercise mission objectives, infected combat/AI, dynamic event outcomes, save/load and process/browser restart at runtime.
- [ ] Capture and review actual title, gameplay and mobile screenshots; apply the user's visual feedback to composition, lighting, UI spacing and scene polish.
- [ ] Measure load time, frame-time distribution, memory, stutters and stability on named low-end desktop and mobile hardware.
- [ ] Publish a closed/private itch.io test page or restricted HTML5 build for the first human visual review.
- [ ] Create/push the dedicated GitHub repository and preserve the project commit history.
- [ ] Complete the remaining five main mission flows, full districts, final character animation/audio and other planned open-world systems.

## Blockers / environment limits

1. Godot 4.8 editor/runtime and export templates are not installed in this build environment; outbound GitHub downloads are unavailable. GDScript parsing, import, Web export and interactive browser gameplay cannot be executed here.
2. The Web GitHub Actions workflow is configured but has not run because the project has not been pushed to its remote repository.
3. The GitHub connector can write to existing repositories but does not expose repository creation. Do not push into the unrelated `afterglow-story-game` repository.
4. The user's HP EliteBook 840 G4 and a physical mobile device have not been benchmarked by this environment.
5. No itch.io project/page has been created and no public game build has been uploaded.

## Latest checks

- `python tools/validate_project.py`: PASS, 8 groups.
- `python -m unittest discover -s tests -v`: PASS, 28 tests.
- `pytest -q`: PASS, 28 tests / 84 subtests.
- Python compile checks for browser smoke, packager and validator: PASS.
- YAML parse: PASS for `web-export.yml`, `validate.yml`, `windows-release.yml`.
- Godot headless editor import: NOT RUN (engine unavailable).
- Godot Web export templates / Web export: NOT RUN.
- Playwright browser startup and gameplay: NOT RUN (no exported game build).
- Actual mobile device/touch test: NOT RUN.
- User visual review of current revision: NOT YET REQUESTED; review build is not available.
- Low-end PC/mobile FPS and memory benchmark: NOT RUN.
- GitHub remote push and itch.io upload: NOT RUN.

## Next action

Push the source to the dedicated repository, run `.github/workflows/web-export.yml`, inspect its exported Web build and QA screenshots, fix all Godot/parser/browser/runtime defects, then provide the user with a named visual-review build and exact scene-specific feedback request.
