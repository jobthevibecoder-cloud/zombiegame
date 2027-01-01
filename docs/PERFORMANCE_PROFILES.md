# Performance and visual-quality strategy

## Goal

Keep one consistent art direction across hardware tiers. A slower laptop should reduce the *cost of rendering*, not replace the game's visual identity or story content with an inferior build.

## Baseline rendering decisions

- Godot 4.8 Compatibility renderer (OpenGL).
- Stylized, low-poly environment with a restrained coastal palette.
- Geometry-first surface detail; compact materials; no large texture libraries.
- One directional sun and a small number of local lights.
- No real-time global illumination, ray tracing, volumetric lighting, or expensive screen-space effects.
- Fog and warm/cool lighting do most of the atmosphere work.
- The current slice is a single district; future city districts should be streamed or loaded as separate scenes rather than held in memory at once.

## Profiles

| Profile | FPS cap | Directional shadows | Shadow distance | Intended use |
|---|---:|---|---:|---|
| Low | 30 | Off | 30 m shadow range; 56 m camera far plane; denser fog | Intel integrated graphics / thermally constrained laptops |
| Balanced | 45 | On | 42 m shadow range; 74 m camera far plane | Mid-range integrated or entry dedicated GPU |
| High | 60 | On | 58 m shadow range; 90 m camera far plane | More capable desktop GPUs |

Profiles do not change mission scripting, event eligibility, character data, or world-state rules. Low reduces far-plane visibility, increases atmospheric fog, disables directional shadows and lowers local fill-light energy; Balanced and High increase view distance and lighting cost. They are intended to preserve consistent gameplay content across PCs.

## Future quality work

Before adding larger districts, add:

1. Distance-based detail for props and foliage.
2. MultiMesh batching for repeated street furniture and vegetation.
3. Visibility and occlusion strategy per district block.
4. Configurable render scale only after checking the active renderer supports the intended setting.
5. A small benchmark scene and repeatable frame-time captures on the target HP laptop.
6. Load/unload tests for the district streaming boundary.

## Hardware reality

The HP EliteBook 840 G4's dual-core i7-7600U, 8 GB RAM and Intel integrated GPU can work on a small Compatibility-renderer project, but it is below Godot's recommended smooth-development configuration for a simple 3D project. Low profile is the starting point, not a promise of a specific frame rate. Do not force High mode to chase a number.
