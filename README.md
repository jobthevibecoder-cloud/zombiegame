# SIREN ZERO — Browser-first Godot 4.8 survival game

SIREN ZERO is an original 3D zombie-survival project set in the fictional coastal city of Mawimbi. The first player-facing delivery is an HTML5 browser build on itch.io. Low-end PCs and mobile browsers are explicit design targets; standalone Windows and native mobile builds are later options.

> **Current status:** The hero-street production slice and rigged Job character pilot have been merged into `main` at `c8364d27bf62ee188da67b388f5e1565c4b7ae95` and deployed to [GitHub Pages](https://jobthevibecoder-cloud.github.io/zombiegame/). The merged build passed Godot 4.8 validation, gameplay regression tests, Web export, Chromium desktop/mobile gameplay QA, release browser startup and the Pages deployment workflow. Physical-device performance, final character outfitting, visual review and itch.io publication remain outstanding.

## First Web playtest scope

**Visual status:** The current browser build is a playable vertical slice with a procedural blockout and selected sourced materials/props. It is not yet the approved realistic final art pass. The next quality gate is one complete Kijani Ward hero street with believable architecture, a rigged human character, cinematic lighting and selective neon-retro signage.

- Godot 4.8 / GDScript / Compatibility renderer.
- One connected starter district: Kijani Ward / Old Port.
- Procedural 3D blockout with a restrained coastal palette; final realistic PBR art direction is in production.
- Third-person movement/camera, melee, sprint/crouch, survival meters and supplies.
- Basic infected roaming, noise response, pursuit and attack.
- Interactable terminals, pickups, shelter, NPC dialogue and player choices.
- Three mission flows implemented in gameplay source: **The Siren**, **Roofline Radio**, and **Market Without Doors**. Runtime progression is not yet verified.
- Full eight-main-mission / eight-side-mission / twelve-event narrative database retained as content data; later chapters are not all playable missions yet.
- Dynamic event director with authored eligibility, weighted selection, cooldowns, response-specific consequences and per-save caps.
- Persistent world flags, relationships and versioned JSON saves with backup/fallback loading.
- Low / Balanced / High rendering profiles; Web builds start on Low.
- Responsive touch UI: virtual movement stick, drag look, HIT / ACT / RUN actions, quick supplies, pause and journal.

This is a **vertical-slice source project**, not the completed multi-district open-world game. Vehicles, the remaining five main mission flows, full civilian/companion AI, advanced navigation, finished animation, authored audio, additional districts and release QA remain future production work.

## Why Web first

A single-threaded Godot Web export lets players open the game in a browser without installing the Godot editor. The Compatibility renderer is used for WebGL 2 support and older integrated graphics. The trade-off is that WebAssembly/WebGL can be slower than native builds, especially on phones, so the first browser release intentionally starts with one district and a Low rendering profile.

The game scales rendering cost while preserving the same art direction and mission content:

| Profile | FPS cap | 3D resolution scale | Shadows | View distance |
|---|---:|---:|---|---:|
| Low | 30 | 0.60 | Off | 56 m |
| Balanced | 45 | 0.86 | On | 74 m |
| High | 60 | 1.00 | On | 90 m |

These are starting settings, not measured performance claims. See [`docs/WEB_PERFORMANCE.md`](docs/WEB_PERFORMANCE.md).

## Controls

### Desktop browser

| Input | Action |
|---|---|
| W / A / S / D | Move |
| Mouse / right-drag | Look around |
| Arrow keys | Look around |
| Shift | Sprint |
| Space | Jump |
| Ctrl | Crouch / move slowly |
| E | Interact / collect |
| Left mouse button | Melee attack |
| 1 / 2 / 3 | Use food / water / medicine |
| Tab | Field journal |
| Esc | Pause / resume |

### Touch devices

Left virtual stick moves; JUMP jumps; right-side dragging looks around; HIT, ACT and RUN handle combat/interactions/sprinting; FOOD/WATER/MED are quick supplies; PAUSE and LOG open the pause menu and field journal. The touch layout is implemented in source but still requires a real mobile browser review.

## Build and run locally

Install Godot **4.8 stable Standard (not .NET)** and the matching Web export templates from the [official download page](https://godotengine.org/download/). On a fresh checkout, fetch the CC BY 4.0 rigged player pilot before importing the project:

```sh
python tools/fetch_character_pilot.py
```

The downloader validates the GLB header, rig, four required clips and triangle budget, and writes a SHA-256 audit report. The binary is not committed; the Web workflow fetches it automatically. Open `project.godot` in Godot Project Manager and press F5 for a local editor run.

For release Web export:

```sh
godot --headless --editor --path . --quit
godot --headless --path . --export-release Web build/web/index.html
python tools/package_web_release.py
```

The packager creates:

- `dist/SIREN_ZERO_web_html5.zip`
- `dist/SIREN_ZERO_web_html5.zip.sha256`

It enforces packaging guards and keeps `index.html` at the ZIP root, as required for an itch.io HTML project. To test an exported build locally, serve it over HTTP (never open the HTML directly using `file://`):

```sh
python -m http.server 8765 --directory build/web
```

Then open `http://localhost:8765`.

## Automated Web QA

A separate **Web QA** debug preset enables the Autopilot browser bridge. The QA interface is debug-only and is not included in the release Web preset.

```sh
godot --headless --path . --export-debug "Web QA" build/web-qa/index.html
python -m pip install playwright
python -m playwright install chromium
python qa/browser_smoke.py --web-dir build/web-qa --gameplay --evidence-prefix web_qa
python qa/browser_smoke.py --web-dir build/web --evidence-prefix web_release
```

The debug Web test verifies a deterministic fresh start, player movement via ordinary W-key input, save creation, save persistence after a browser reload, Continue restoring the mission/player position, mobile virtual-joystick movement, mobile right-side camera look, and desktop/mobile screenshot evidence. It does not prove every mission, combat balance, all touch gestures, long-session stability or compatibility with every phone/browser.

## Cloud build

`.github/workflows/web-export.yml` is configured to:

1. Run static/Python tests.
2. Download Godot 4.8 and Web export templates and verify their SHA-512 checksums.
3. Import the project and run a headless startup smoke.
4. Export release and debug QA Web builds.
5. Package the release build for itch.io.
6. Run Chromium QA for desktop movement and mobile touch controls.
7. Upload the Web ZIP, checksum, screenshots and JSON evidence as a GitHub Actions artifact.

The workflow has run successfully on the current repository. The latest recorded run for commit `b77cd7ddbd9d0705063027db4a3b89e60cc38c19` completed validation, Web export and browser QA, and the Pages build is deployed. Check `progress.md` for the latest evidence and limitations.

## itch.io publishing shape

Create an itch.io project with **Kind of project: HTML** and upload the generated release ZIP. Keep `index.html` at the ZIP root. The project has not yet been uploaded to itch.io. Publishing happens only after Godot import/export, browser QA, actual mobile review, visual review and performance checks pass.

## Project structure

- `docs/world_bible.md` — world, characters, districts, lore and endings.
- `data/characters.json` — principal character records.
- `data/mission_database.json` — main missions, side missions and event templates.
- `autoload/` — world state, narrative loader, mission flow and event scheduler.
- `scripts/` — player, infected, environment generation, HUD and gameplay coordination.
- `qa/` — Autopilot bridge, scenario runner, browser smoke test and visual-review checklist.
- `tests/` — Python source/data/packaging contract tests.
- `AUTOPILOT_PLAN.md`, `progress.md`, `docs/AUTOPILOT_TEST_REPORT.md` — acceptance criteria and evidence status.
- `.github/workflows/web-export.yml` — cloud Godot Web export, itch.io ZIP packaging and browser QA.
- `.github/workflows/windows-release.yml` — optional later Windows standalone export.

## Current verification status

- Latest commit `b77cd7ddbd9d0705063027db4a3b89e60cc38c19` has successful GitHub Actions validation and Web-build workflows.
- The Web workflow performs Godot 4.8 import/startup, export, browser QA and deployment; see the linked run evidence in `progress.md`.
- Browser QA includes desktop traversal/save-reload and emulated touch-control scenarios, plus optional callback-cadence and renderer-counter evidence.
- Low-profile Web 3D render scale is currently 0.60; UI remains full resolution.
- Concrete footstep effects are connected to grounded movement.

These CI results do not establish real low-end PC or physical-mobile performance. A software-rendered browser sample had only four callbacks and a 466.6 ms median; treat that as a test-runner warning, not a representative GPU benchmark. Real-device profiling, user visual approval, long-session stability and itch.io publication remain outstanding. See `progress.md` for the current evidence and next work slice.

## Visual review responsibilities

The user is the visual reviewer, not the technical QA operator. When a named review build is ready, the exact scene, view and questions will be stated. The reviewer should focus on composition, lighting, player scale, HUD readability, clipping, scene repetition, camera comfort and touch-control placement—not terminal commands, logs, coding or FPS measurements. See [`qa/visual_review_checklist.md`](qa/visual_review_checklist.md).

## Licenses and original content

The story, dialogue, world and game-specific code are original to SIREN ZERO. No *Train to Busan* characters, scenes, script, logos, music or extracted game assets are included. Third-party assets and their required credits are recorded in `docs/ASSET_REGISTER.md`.

The current player character pilot is “Short Man” from **Base Bodies by vinish.dev**, licensed CC BY 4.0. Credit: “Base Bodies” by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0. It is a temporary visual pilot with a plain base-layer outfit, not the final Job design.
