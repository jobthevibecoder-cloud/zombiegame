# SIREN ZERO — Web-first build and play guide

## Player experience target

The first public playtest is an HTML5 game hosted on itch.io. A player should open the itch.io page and play in the browser without installing Godot. The game targets low-end desktop PCs and mobile browsers using the Compatibility renderer and a single-threaded Web export.

**Important:** This source package is not yet the playable Web release. A Godot 4.8 import, Web export and browser run are still outstanding. Do not upload this source ZIP to itch.io as if it were a finished HTML5 game.

## For a developer or local build

Requirements:

- Godot 4.8 stable Standard (not .NET).
- Godot 4.8 Web export template installed in the editor.
- Python 3.11+ for source validation, packaging and browser QA.
- Playwright + Chromium for automated browser QA.

### Import the project

1. Extract the source archive.
2. Open Godot Project Manager and select Import.
3. Choose `project.godot`.
4. Open the project and wait for import to finish.
5. Press F5 to run the game in the editor.

### Export the release Web build

From the project root, with Godot 4.8 Web export templates installed:

```bash
godot --headless --editor --path . --quit
godot --headless --path . --export-release Web build/web/index.html
python tools/package_web_release.py
```

This creates `dist/SIREN_ZERO_web_html5.zip` and a `.sha256` checksum. The ZIP must contain `index.html` at its root. Serve `build/web` over HTTP for local browser testing; do not open `index.html` directly using `file://`.

### Run browser tests

The Web QA preset creates a debug build with a debug-only QA bridge. It is never used in the public itch.io package.

```bash
godot --headless --path . --export-debug "Web QA" build/web-qa/index.html
python -m pip install playwright
python -m playwright install chromium
python qa/browser_smoke.py --web-dir build/web-qa --gameplay --evidence-prefix web_qa
python qa/browser_smoke.py --web-dir build/web --evidence-prefix web_release
```

The QA browser run is designed to verify a deterministic fresh start, desktop W-key movement, save creation, save persistence across a browser reload, Continue restoring the saved mission/player position, mobile viewport startup, virtual-joystick movement and right-side touch camera look. It captures desktop/mobile screenshots and a JSON result under `qa/evidence/`. It does not prove all missions, full combat balance, every touch gesture, multi-hour stability or every phone/browser combination.

### Cloud build

`.github/workflows/web-export.yml` is configured to run on GitHub Actions. It validates source, downloads and verifies Godot 4.8/export templates, imports the project, exports release and QA Web builds, packages the itch.io ZIP, runs Chromium QA and uploads the ZIP/checksum/screenshots as a workflow artifact. The workflow itself has not run until the source is pushed to the dedicated repository.

## Graphics and device guidance

- Start with the Low profile on older integrated graphics and mobile web.
- Balanced and High profiles are available for stronger devices.
- All profiles keep the same story and world content; only rendering cost changes.
- Low / Balanced / High settings are initial design values, not measured performance guarantees.

## Controls

### Desktop browser

| Input | Action |
|---|---|
| W / A / S / D | Move |
| Mouse | Look |
| Shift | Sprint |
| Ctrl | Crouch / move slowly |
| E | Interact / collect |
| Left mouse button | Melee attack |
| 1 / 2 / 3 | Use food / water / medicine |
| Tab | Field journal |
| Esc | Pause / resume |

### Touch browser

- Left virtual stick: movement.
- Drag on the right half of the scene: camera look.
- HIT: melee attack.
- ACT: interact / collect.
- RUN: sprint while held.
- FOOD / WATER / MED: quick-use supplies.
- PAUSE and LOG: pause menu and field journal.

The touch arrangement and portrait/landscape fit still require review on an actual phone.

## User visual review

The user is the visual reviewer, not the technical QA operator. When a named review build is ready, the request will specify exactly which scene and device view to inspect. A review should focus on composition, lighting, player scale, HUD readability, clipping, scene repetition, camera comfort and how touch controls sit over the world. No terminal commands, coding or performance measurements are expected from the user.

## Current limitations

- Only Kijani Ward / the starter district is in the first web test scope.
- Only the first three main mission flows are implemented in gameplay; the full eight-mission database is included as narrative data.
- Character animation, final audio, advanced infected navigation, vehicles, the remaining districts and the remaining five main missions are planned work.
- No current Web export, itch.io upload, real mobile device verification or low-end hardware benchmark has been completed.
