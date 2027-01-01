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
| Low | 30 | 0.72 | Off | 56 m | Older integrated graphics and mobile web |
| Balanced | 45 | 0.86 | On | 74 m | Mainstream integrated graphics |
| High | 60 | 1.00 | On | 90 m | Strong desktop hardware |

The Compatibility renderer uses bilinear 3D resolution scaling. Lower scales reduce the 3D render buffer but soften the image; they do not replace profiling or optimization. All profiles retain the same mission and world logic.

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
