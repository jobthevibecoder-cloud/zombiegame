# SIREN ZERO — Browser-first Godot 4.8 survival game

SIREN ZERO is an original 3D zombie-survival project set in the fictional coastal city of Mawimbi. The first player-facing delivery is an HTML5 browser build on itch.io. Low-end PCs and mobile browsers are explicit design targets; standalone Windows and native mobile builds are later options.

> **Current status:** Web export preset, responsive HUD, mobile touch controls, low-cost Web defaults, itch.io packager, debug-only browser QA bridge and cloud Web export workflow are present in source. A Godot 4.8 Web export has **not yet been produced or runtime-tested**. This source package is not itself the playable browser build.

## First Web playtest scope

- Godot 4.8 / GDScript / Compatibility renderer.
- One connected starter district: Kijani Ward / Old Port.
- Procedural low-poly 3D environment with a restrained coastal palette.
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
| Low | 30 | 0.72 | Off | 56 m |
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

Install Godot **4.8 stable Standard (not .NET)** and the matching Web export templates from the [official download page](https://godotengine.org/download/). Open `project.godot` in Godot Project Manager and press F5 for a local editor run.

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

The workflow is configured but has not run; the project must first be pushed to the dedicated GitHub repository.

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

## Current source-test results

- `python tools/validate_project.py`: 8 static validation groups passed.
- `python -m unittest discover -s tests -v`: 28 tests passed.
- `pytest -q`: 28 tests / 84 subtests passed.
- HUD viewport-size API regression: fixed after user-reported Godot 4.8 parser error; static regression test passes.
- Python compilation checks and YAML parsing passed.

These checks validate data/source contracts and packaging code; they do **not** parse GDScript or replace Godot/browser gameplay tests. Godot import/export, Playwright runs on an exported build, actual visual inspection and real-device performance measurements remain outstanding.

## Visual review responsibilities

The user is the visual reviewer, not the technical QA operator. When a named review build is ready, the exact scene, view and questions will be stated. The reviewer should focus on composition, lighting, player scale, HUD readability, clipping, scene repetition, camera comfort and touch-control placement—not terminal commands, logs, coding or FPS measurements. See [`qa/visual_review_checklist.md`](qa/visual_review_checklist.md).

## Licenses and original content

The story, characters, dialogue, procedural geometry and game-specific code are original to SIREN ZERO. No *Train to Busan* characters, scenes, script, logos, music or extracted game assets are included. Third-party assets may be added only after checking and recording their license in `docs/ASSET_REGISTER.md`.
