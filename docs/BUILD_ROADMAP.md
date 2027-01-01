# SIREN ZERO — Web-first production roadmap

## Milestone 0.5 — browser-first vertical slice (current)

- [x] Godot 4.8 project skeleton and Compatibility renderer.
- [x] Procedural Kijani Ward starter district.
- [x] Third-person movement, camera, sprint, melee and survival stats.
- [x] Basic infected awareness/pursuit and noise response.
- [x] First three mission flows and choice-driven market resolution.
- [x] Dynamic event director, persistent state and save foundations.
- [x] Low / Balanced / High graphics profiles.
- [x] Single-threaded Web export preset for itch.io; no cross-origin isolation requirement.
- [x] Responsive HUD, menu/dialogue layout and touch controls.
- [x] Itch.io ZIP packager and checksum generation.
- [x] Debug-only browser QA interface, deterministic start, input injection and telemetry.
- [x] Playwright desktop movement and mobile joystick scenario definitions.
- [ ] Godot headless import and Web export run.
- [ ] Chromium release startup + desktop/movement/mobile joystick tests.
- [ ] Actual browser screenshots and human visual review.
- [ ] Verify Web save persistence, reload and error recovery.
- [ ] Benchmark low-end desktop and real mobile hardware.

## Milestone 0.6 — Kijani Ward production polish

- [ ] Replace placeholder character meshes with original rigged characters and locomotion/combat animation.
- [ ] Add original ambient sound, footsteps, infected vocalizations and spatial mix.
- [ ] Add interiors and navigation meshes for key buildings.
- [ ] Improve infected navigation, obstacle avoidance and indoor movement.
- [ ] Add survivor schedules, companion follow/hold commands and social encounters.
- [ ] Expand Kijani Ward and Old Port with authored points of interest.
- [ ] Implement side missions and additional event resolutions.
- [ ] Refine mobile touch ergonomics, accessibility, font scaling and reduced-motion options.

## Milestone 0.7 — world simulation

- [ ] Stream district chunks and persist district-level state.
- [ ] Add horde migration, noise propagation, weather and time-of-day effects.
- [ ] Add vehicle repair and driving; boats remain a later milestone.
- [ ] Add crafting, safehouse upgrades and resource economy.
- [ ] Implement remaining five main mission flows and branching consequences.

## Milestone 0.9 — itch.io closed playtest

- [ ] Create an itch.io HTML5 project with restricted/unlisted access for review.
- [ ] Upload a verified ZIP with `index.html` at the ZIP root.
- [ ] Supply concise controls, save-storage warning, browser requirements and known issues.
- [ ] Collect visual feedback from the user and a small group of testers.
- [ ] Fix blockers and major defects; rerun browser and regression tests.

## Milestone 1.0 — public Web release candidate

- [ ] Complete all planned districts and eight main story missions.
- [ ] Finish art/audio/animation, accessibility, settings and localization pass.
- [ ] Run full browser/device regression, memory, performance, save integrity and compatibility matrix.
- [ ] Verify Chromium, Firefox and Safari/WebKit where available; test at least one real mobile browser.
- [ ] Publish itch.io page, screenshots, trailer captured from the actual build, changelog and known issues.
- [ ] Optional later: Windows standalone and native mobile packaging.

## Quality philosophy

Preserve composition, silhouettes, color language, material readability, landmark identity and gameplay information across presets. Scale rendering cost, shadow distance, resolution scale, effect quality and active population. Never make quality mode silently change mission logic, world content or gameplay balance. Do not claim low-end or mobile compatibility until it has been measured on named hardware.
