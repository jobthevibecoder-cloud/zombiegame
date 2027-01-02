# SIREN ZERO — Web and Low-Spec Performance Strategy

## Product direction

The browser build is the first player-facing target. itch.io HTML5 is the intended public distribution channel after a verified build and visual review. Windows standalone and native mobile builds are later alternatives, not prerequisites for the first public playtest.

## Web platform constraints

- Godot 4.8 GDScript project; no C# or GDExtension dependency.
- Compatibility renderer, the Godot renderer supported for WebGL 2 exports.
- Single-threaded Web export to avoid cross-origin-isolation headers and improve compatibility with itch.io embeds.
- Export entry point must remain `index.html`.
- Keep all exported files relative and self-contained; no runtime CDN dependency.
- No cross-origin isolation requirement, no SharedArrayBuffer threads, and no third-party scripts in the exported game shell.

## Visual-quality principle

Keep the art direction, scene composition, palette, landmark identity, mission content, and interaction information consistent across devices. Scale rendering cost rather than replacing the world with a different low-quality version.

## Runtime profiles (starting values, not measured results)

| Profile | FPS cap | 3D resolution scale | Shadows | View distance | Intended use |
|---|---:|---:|---|---|---|
| Low | 30 | 0.60 | Off | 56 m | Older integrated graphics and mobile web |
| Balanced | 45 | 0.86 | On | 74 m | Mainstream integrated graphics |
| High | 60 | 1.00 | On | 90 m | Strong desktop hardware |

The Compatibility renderer uses bilinear 3D resolution scaling. The Low profile was reduced to 0.60 in the latest Web rendering trial; UI remains full resolution. Lower scales reduce the 3D render buffer but soften the image; they do not replace profiling or optimization. All profiles retain the same mission and world logic. The 0.60 value is a trial setting, not a proven optimum; compare image clarity and frame pacing on representative hardware before treating it as final.

## Content and loading budgets

- First web playtest target: one streamed district only (Kijani Ward / Old Port starter area).
- Avoid loading future districts into memory before their mission/world transition.
- Prefer shared materials, low-polygon reusable props, compact geometry, and limited dynamic lights.
- Keep distant infected inactive or despawned; maintain only a bounded nearby active population.
- Keep the itch.io ZIP comfortably below its 500 MB extracted-content ceiling; aim for a much smaller first-playtest package to reduce mobile download friction.
- Browser save data uses the browser's persistent game storage. Private browsing, clearing site data, or browser storage eviction may remove it; this needs a player-facing notice and a runtime save/reload test.

## Acceptance measurements (must be observed, never assumed)

For each real browser/device run, record:
- Browser/version, OS, viewport resolution, device class, quality profile.
- Time from first page load to interactive title screen.
- Frame-time samples and sustained FPS during a 2-minute route.
- Peak/steady memory when available from browser or engine telemetry.
- Console/engine errors, visual artifacts, stutters, and tab crashes.
- Save, reload, and browser refresh behaviour.

Do not claim “runs on low-end PCs” or “mobile ready” until a named low-end desktop and at least one real mobile browser have been exercised. Web exports are generally slower than native builds on mobile; the web version prioritizes reach and convenient access.


## Latest browser instrumentation — 2027-01-02

The browser QA harness can optionally record `requestAnimationFrame` callback cadence on desktop and emulated-mobile contexts, and debug QA telemetry can report draw calls, primitive counts and video-memory counters.

Interpretation limits:

- `requestAnimationFrame` cadence is browser callback timing, not GPU frame time and not a direct measurement of game rendering cost.
- Headless Chromium may use software rendering; callback timing from that environment is not representative of a physical integrated GPU.
- Emulated mobile tests validate viewport and input paths, not the CPU/GPU, thermal, battery or memory behaviour of a real phone.
- Renderer counters must be interpreted according to their engine/API units and availability; do not compare unlike counters across browsers without validation.

The previously observed software-rendered desktop sample contained only four callbacks with a 466.6 ms median. Treat it as a low-confidence warning requiring a repeat on actual hardware, not as a claim that the game runs at that frame rate on user devices.

Latest pushed commit: `b77cd7ddbd9d0705063027db4a3b89e60cc38c19`. Its validation and Web-build workflows completed successfully. This is CI evidence for the build and browser test environment, not real-device performance certification.
