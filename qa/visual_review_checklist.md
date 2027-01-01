# SIREN ZERO — Visual Review Card

**Reviewer role:** Human visual reviewer. No coding, logs, terminal commands, or performance measurements are expected from the reviewer.

The development/QA workflow owns parser checks, gameplay logic, automated scenarios, browser console errors, frame-time telemetry, memory observations, save/load checks, and regression testing. The human reviewer owns visual taste and clarity: composition, atmosphere, readability, framing, animation feel, and whether scenes look polished.

## When a review build is supplied

Please use the exact build and browser/device named in the request. Do not spend time testing unrelated systems.

### Desktop browser pass

1. Open the game at 100% browser zoom and use a 16:9 window if possible.
2. Inspect the title screen for 10 seconds. Check hierarchy, title legibility, empty space, color balance, and whether the menu feels like a finished game.
3. Start a new game and remain at the spawn point for 10 seconds. Check camera framing, horizon, player scale, lighting, scene depth, fog, building silhouettes, and HUD placement.
4. Walk to the nearest street corner and rotate the camera slowly. Check for pop-in, clipping, distracting repetition, texture/material inconsistency, and camera discomfort.
5. Approach the first interactable and inspect the prompt. Check that it is easy to notice without obscuring the scene.

### Mobile browser pass (only when a mobile build is provided)

1. Open in landscape first; then rotate to portrait if the build supports it.
2. Check that the title and menu fit without scrolling or clipped buttons.
3. Check that the left movement pad, right look area, and action buttons do not cover important scenery or each other.
4. Walk and rotate the camera while keeping a finger on each side. Note whether the controls feel visually understandable and whether the HUD remains readable.

## Feedback format

For each issue, send:

- **Where:** title screen / spawn / street / shelter / dialogue / mobile controls.
- **What you saw:** one sentence.
- **What feels wrong:** clipped, too dark, too bright, empty, repetitive, confusing, too small, too crowded, camera uncomfortable, etc.
- **What you expected:** one sentence or reference image if you have one.
- **Evidence:** screenshot or a short screen recording if convenient.

Classify each note as:
- **Must fix:** blocks play or makes important information impossible to see.
- **Should fix:** clearly harms polish/readability.
- **Taste:** optional preference or alternate art direction.

One review pass should focus on the named scene and questions only. Do not feel responsible for checking crashes, FPS, saves, or code; those belong to the automated/technical QA loop.
