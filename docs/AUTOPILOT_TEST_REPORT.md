# SIREN ZERO — Godot Autopilot QA report

**Updated:** 2027-01-02  
**Scope:** Sprint 1 stability fixes on `feature/sprint-1-camera-survival-2027-01-02`  
**Latest code commit:** `5237caf0733c9677f94fcce749c986e0da5e3a95`  
**Pull request:** [#2 — Sprint 1: camera collision and survival feedback](https://github.com/jobthevibecoder-cloud/zombiegame/pull/2)  
**Current status:** CI verified; awaiting merge and main/Pages deployment.

## Sprint 1 implementation

| Area | Change | Runtime coverage |
|---|---|---|
| World limits | Four invisible perimeter StaticBody3D collision barriers around the current finite ward | Ray checks confirm east, west, north and south barriers exist in physics space |
| Third-person camera | Five obstruction rays (centre, left, right, upper and lower samples) with a safe clearance margin | Camera remains extended in open space, pulls in near a wall and restores after the wall is removed |
| Player damage | 0.45-second grace period; non-positive and overlapping rapid hits are ignored | First hit applies, rapid second hit is blocked, later hit is accepted |
| Damage readability | Damage signal drives a brief red screen flash and HP-loss/remaining-health text | HUD feedback appears on accepted damage |

These are mechanical stability changes. They do not constitute a final art pass or a full combat/mission redesign.

## Verified GitHub Actions evidence

- [Validation run 53248641033](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53248641033) — **PASS**. Python/static contract checks and Godot 4.8 import.
- [Web workflow run 53248637356](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53248637356) — **PASS**. Godot 4.8 import, headless startup, mission and restart scenes, existing gameplay regression scenes, all new Sprint 1 scenes, release/debug Web exports, itch.io ZIP packaging, Chromium gameplay/startup tests and artifact upload.
- QA artifact: [SIREN_ZERO_web_html5 (18444973665)](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53248637356/artifacts/18444973665), 49,763,494 bytes. Includes browser QA screenshots/JSON, release package/checksum, Web build files and licensed character audit evidence.

### Godot headless scene tests — PASS

- Project import and headless startup.
- Opening mission progression and restart progression.
- Roadside entrances and camera navigation.
- New finite-world boundary collision checks.
- New multi-ray camera obstruction and recovery check.
- New damage cue and hit-grace check.
- Supermarket searches and item depletion.
- Grounded footstep cadence.
- Hero art and spatial audio.
- Jumping and furnished-home checks.

### Chromium debug gameplay — PASS

The QA browser exercised the debug Web export at desktop 1280×720 and a mobile-emulated 390×844 viewport. Assertions passed for:

- Fresh game start and player activation.
- Pause and resume.
- Ordinary keyboard movement.
- Save creation, browser reload, mission persistence and exact player-position restoration.
- Continue after reload and checkpoint restart.
- Jumping, camera rotation and market shelf search/depletion.
- Mobile touch controls: joystick movement, right-side camera look and jump.
- No browser JavaScript errors were reported.

Selected test values from the run:
- Desktop movement delta: 2.1974 world units.
- Desktop camera yaw delta: 0.3227 radians.
- Restored player-position delta after reload: 0.0.
- Mobile joystick movement delta: 5.5908 world units.
- Mobile camera yaw delta: 0.352 radians.

### Chromium release startup — PASS

The release Web export rendered its canvas at desktop 1280×720 and mobile-emulated 390×844 with no JavaScript errors. The release startup test does not assert the debug-only QA bridge or full gameplay.

## Performance caution — not a hardware benchmark

The QA browser reported **Chromium / SwiftShader**, which uses software rendering in this CI environment. A mobile-emulated game snapshot reported:

| Metric | CI snapshot |
|---|---:|
| Godot-reported FPS | 7 |
| Godot frame time | 126.6 ms |
| Draw calls | 541 |
| Scene nodes | 1,362 |
| Primitives | 137,125 |
| Static memory | 56,312,452 bytes (~56.3 MB) |
| Video memory | 69,105,714 bytes (~69.1 MB) |
| Physics frame time | 3.2 ms |

These figures are a **CI software-rendering warning** and justify a dedicated draw-call, geometry, material and node-count optimisation pass. They are not a measurement of a real Android phone or the user's Windows laptop. Browser callback cadence reported by the same software-renderer run is not GPU frame time and must not be used as target-device FPS.

## Deployment state

- The Sprint 1 Web workflow ran on a feature branch. Its Pages upload step was **skipped by design**.
- The public Pages site continues to serve the existing `main` build until PR #2 is merged and the main Web workflow deploys.
- No claim is made that a separate remote interactive-browser session or a physical-device test was performed.

## Remaining risks / next work

| Priority | Item | Status |
|---|---|---|
| High | Profile and optimise rendering for low-end PC/mobile budgets | Next milestone; CI software-renderer snapshot is slow |
| High | Test frame time, memory and stability on real low-end Windows and Android devices | Not yet performed |
| Medium | Expand full combat/infected interactions and longer mission scenarios | Not covered by this Sprint 1 gameplay pass |
| Medium | Build final Job survivor outfit and authored NPC models | Current rig is a character pilot; final outfit/art remains |
| Medium | Continue realistic authored street/supermarket dressing | Existing environment remains a procedural vertical-slice pass |
| Medium | Test long-session stability, browser compatibility outside Chromium and thermal behaviour | Not yet performed |
| Release gate | Publish as a finished game | Not approved; physical-device checks and visual review still needed |

## Release position

Sprint 1 is **CI-verified and ready for merge**. It is not a final-game release. Merge/deployment must be followed by a successful main Web workflow and Pages deploy; performance and visual acceptance on actual target devices remain outstanding.
