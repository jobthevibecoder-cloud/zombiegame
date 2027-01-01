# SIREN ZERO — Godot Autopilot Plan

**Plan version:** 0.5.2-web-hotfix
**Engine target:** Godot 4.8 stable, GDScript
**First release target:** HTML5 browser build for itch.io
**Renderer:** Compatibility (GL Compatibility)
**Primary constrained PC:** HP EliteBook 840 G4, Core i7-7600U, 8 GB RAM, Intel integrated graphics, 256 GB SSD
**Additional target:** mobile browsers on modest Android/iOS devices

## Product goal

Build an original, story-led 3D zombie-survival game in the fictional coastal city of Mawimbi. The first player-facing release is a browser-playable HTML5 build hosted on itch.io. It should preserve a strong visual identity while remaining responsive on low-end PCs and mobile browsers. The initial public test is a polished Kijani Ward vertical slice; the complete multi-district open-world game remains a later milestone.

The user's role is visual review: composition, atmosphere, material readability, lighting, scene consistency, character scale, camera comfort, interface readability and touch-control placement. The developer/Autopilot workflow owns code inspection, engine parsing, browser automation, gameplay logic tests, console errors, save/load checks, regression and performance measurements. Provide the user with explicit visual tasks only when a named exported review build exists.

## Current scope — 0.5.x Web vertical slice

- Title menu, new game, continue, pause and settings with responsive compact layout.
- Procedural low-poly Kijani Ward / Old Port starter environment.
- Third-person movement, camera, sprint and crouch; desktop keyboard/mouse plus touch joystick and drag-look.
- Mobile attack, interact, sprint, quick supplies, pause and field-journal controls.
- Melee, basic infected awareness/pursuit/attack and player damage.
- Interactions, supplies, inventory and survival meters.
- First three mission flows and a market choice.
- Dynamic event director and persistent world state.
- Versioned save/load foundation with backup/fallback behaviour.
- Low / Balanced / High rendering profiles; Web starts at Low.
- Single-threaded Web export preset and itch.io ZIP packager.
- Debug-only Autopilot bridge, including browser JavaScript bridge for deterministic Web QA.
- Playwright scenarios for desktop Web startup/movement/save creation and mobile startup/virtual joystick/right-side look.

## Explicitly out of scope for this vertical slice

- Full seven-district city and continuous city simulation.
- Finished character rigs, motion-captured animation, voice acting or final soundscape.
- Navigation-mesh-quality infected/civilian AI, schedules or companion commands.
- Drivable cars, boats, full crafting/economy, and all eight playable main missions.
- Final public itch.io release, compatibility promises, or performance claims before measured tests.

## Architecture

- `autoload/`: global world state, narrative loader, mission flow and event scheduling.
- `scripts/`: main scene orchestration, player, infected, HUD, interactions, pickups and procedural environment.
- `data/`: stable-ID narrative database and principal character records.
- `qa/`: debug-only test bridge, scenario contracts, browser runner, screenshots and QA artefacts.
- `tests/`: Python source/data/resource/packaging contract tests.
- `tools/`: validation and Web package tooling.
- `.github/workflows/`: Godot import, Web release/QA export, browser smoke and optional Windows export workflows.

The Autopilot bridge is enabled only in a debug build when launched with `-- --qa` or included in the dedicated `qa` custom feature. It sends ordinary input events through Godot's input system and reads approved state; it must not directly mark missions complete or fake player interactions. The JavaScript bridge is available only in the debug Web QA export and is not included in the release Web build.

## Web and performance strategy

- Use the Compatibility renderer and single-thread WebAssembly export for broad WebGL 2 compatibility and no cross-origin-isolation dependency.
- Keep the exported game self-contained; no runtime CDN or third-party web scripts.
- Keep `index.html` at the root of the itch.io ZIP.
- Preserve scene composition, palette, silhouettes and gameplay information across profiles.
- Scale rendering cost (3D resolution, shadows, view distance, active nearby population) instead of stripping mission/content features.
- Stream districts; do not simulate the whole city while the player is in Kijani Ward.
- Start the web build on Low quality. The current profile values are starting points, not measured benchmarks.
- Measure frame-time distribution, memory, load time, stutters and stability on named hardware before claiming low-end/mobile compatibility.

## Acceptance criteria — Web-first milestone 0.5

1. Python project/data/resource checks pass.
2. Godot 4.8 headless editor import completes with no script/scene parse errors.
3. Godot creates both the release Web export and debug-only Web QA export.
4. Release build opens in Chromium without fatal JavaScript/engine errors at desktop and mobile viewport sizes.
5. Debug Web build starts a deterministic checkpoint and reports the player state.
6. Desktop W input moves the player through normal Godot input paths.
7. Mobile joystick touch moves the player and right-side touch drag rotates the camera.
8. Save command creates persistent state; reload/continue later verifies persistence across browser refresh.
9. First three missions, event choices, infected interactions and survival systems pass interactive scenarios.
10. Desktop and mobile screenshots are captured and reviewed; clipping, layout and major visual defects are fixed.
11. Low-end PC and actual mobile browser performance is measured; no fabricated FPS or memory claims.
12. itch.io package validates against upload constraints and has `index.html` at ZIP root.
13. No unresolved release blocker or critical defect remains for the tested scope.

## Known environment risks

- Current build environment does not have Godot 4.8 or export templates, so it cannot parse/import/export the project or run the Web build itself.
- The Web workflow is configured but has not run; the source must be pushed to a dedicated GitHub repository.
- GitHub repository creation is not exposed by the connected integration. Do not push into the unrelated `afterglow-story-game` repository.
- The user's laptop and a real mobile device have not been benchmarked in this revision.
- Static tests are not a substitute for Godot parsing, browser gameplay, visual review or device performance tests.

## Iteration policy

Work in bounded feature slices. For each slice: define player-facing acceptance criteria; make the smallest coherent change; run static and automated tests; run Godot headless/editor tests when an engine is available; launch and exercise public input paths; inspect screenshots/logs/telemetry; fix root causes; rerun regression checks; update `progress.md` and `docs/AUTOPILOT_TEST_REPORT.md`. Report verified, partially verified, not tested and subjective visual feedback separately.
