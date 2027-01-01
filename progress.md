# SIREN ZERO — Progress

**Current version:** 0.5.3-visual-direction + hero-street asset work in progress
**Last updated:** 2027-01-01
**Repository:** https://github.com/jobthevibecoder-cloud/zombiegame
**Engine target:** Godot 4.8 stable, GDScript, Compatibility renderer
**Primary platform:** Single-threaded HTML5 Web export for itch.io

## Current milestone

Establish the dedicated GitHub repository as the canonical source, then complete the first realistic neon-retro Kijani Ward hero street as a playable web vertical slice.

## Product direction

SIREN ZERO is an original zombie-survival game set in Mawimbi. Preserve the working third-person exploration, survivor encounters, branching event choices, pause/save loop and survival systems from the first playable prototype.

The approved visual direction is grounded realistic 3D coastal-city environments, believable human proportions, weathered PBR materials, cinematic motivated lighting and atmospheric depth, with selective cyan/teal/magenta/red/amber neon and restrained 1980s/1990s radio/CRT-inspired design. Do not use low-poly/cartoon art as the final direction and do not turn the whole city into generic cyberpunk.

The initial release target is a browser game for low-end PCs and mobile devices. Use the Compatibility renderer, single-threaded Web export, responsive touch controls, scalable rendering cost, streamed districts and baked lighting where appropriate. The user's role is visual review; development and technical QA own code, automated tests, browser input scenarios, save/load, console errors and performance measurements.

## Existing project state (from the inspected local source)

- Godot 4.8 project with Compatibility renderer and GDScript.
- Kijani Ward starter district, player controller, infected prototype, interactables, HUD and pause/save flow.
- First three of eight main mission flows implemented.
- Narrative/world/character/mission data and dynamic event director.
- Responsive HUD and mobile virtual joystick/touch camera/action controls.
- Low/Balanced/High graphics profiles and browser-first Low default.
- Web export preset, release and debug QA export presets, itch.io packaging workflow.
- Autopilot debug bridge, scenario definitions and Playwright browser smoke scripts.
- progress.md, AUTOPILOT_PLAN.md, QA_REPORT documentation, changelog, visual direction and performance docs.
- User supplied gameplay clip reviewed: third-person street traversal, mission card, branching radio event, survivor/prop approaches and pause/save menu observed.
- User reported that the first playable web test allowed movement and that the scenes looked good.
- User found and reported a Godot 4.8 HUD parse error; the get_viewport_rect() calls were corrected to get_viewport().get_visible_rect().size.

## Latest visual work

The approved realistic/neon-retro visual direction is documented in docs/VISUAL_ART_DIRECTION.md. Hero-street work has started locally: shared PBR environment material maps and initial hero assets have been generated/added, and the source currently contains uncommitted changes in autoload/world_state.gd, scripts/hud.gd, scripts/main.gd, scripts/player_controller.gd, scripts/world_generator.gd, docs/ASSET_REGISTER.md, docs/BUILD_ROADMAP.md, docs/AUTOPILOT_TEST_REPORT.md, CHANGELOG.md, tests and validation tools. These changes must be reviewed and tested before being treated as a completed milestone.

## Verification status

**Previously reported source checks:** 8 static validation groups, 28 Python tests and 84 pytest subtests; three workflow YAML files parsed. These counts describe the 0.5.3 baseline, not necessarily the current uncommitted hero-street changes.

**Not yet verified:** Godot headless import/parser on the latest source; Web export; actual Chromium gameplay and Playwright input scenarios; mobile browser/device; save/reload in the exported build; real low-end device frame-time and memory; itch.io upload. Do not claim these passed until executed and evidence is saved.

## Repository status and immediate blocker

The GitHub repository jobthevibecoder-cloud/zombiegame exists, is public, and has admin/push permission for the connected GitHub integration. It is currently empty: repository size is 0, no branches exist, and progress.md was not present at inspection. This progress file is being created as the repository's initial commit. The rest of the project source still needs to be transferred and committed; do not claim the project has been cloned or fully pushed yet.

## Autopilot operating rules

Follow the supplied godot-autopilot-skill.md:
1. Inspect the project and read progress/design/mission/test docs before changing code.
2. Define player-facing acceptance criteria.
3. Make small, reviewable changes and preserve Git history.
4. Run static/unit/integration tests, then launch and exercise the actual build where tools permit.
5. Capture logs, screenshots, gameplay evidence and performance data.
6. Distinguish verified, partially verified, not tested and subjective visual assessment.
7. Never claim gameplay, platform support, visual review or performance results without evidence.
8. Ask the user only for visual/taste decisions and give specific review instructions when a real exported build is ready.

## Next actions

1. Seed the empty GitHub repository with this progress file (initial commit).
2. Transfer the full current Godot project and preserve its commit history where possible.
3. Review and validate the uncommitted hero-street asset changes.
4. Run Godot 4.8 import/parser and fix errors.
5. Run cloud Web release and debug QA exports.
6. Run Playwright desktop movement, interaction, pause and save/reload scenarios; inspect screenshots and browser console.
7. Provide the user a real browser review build and ask for feedback on one defined scene: realism, material quality, neon balance, lighting, character appearance, composition and UI readability.
8. Iterate the hero street before expanding the district.
