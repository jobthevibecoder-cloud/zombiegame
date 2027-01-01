# Asset register

## Sourced assets for M2

| File | Source and license | Use |
|---|---|---|
| `assets/audio/concrete_step_166509.mp3` | [Concrete footstep 1 by Yoyodaman234](https://freesound.org/people/Yoyodaman234/sounds/166509/), CC0 | Public high-quality preview, played at grounded movement cadence |
| `assets/audio/concrete_step_166507.mp3` | [Concrete footstep 3 by Yoyodaman234](https://freesound.org/people/Yoyodaman234/sounds/166507/), CC0 | Public high-quality preview, alternating variation |
| `assets/props/cardboard_box_01/` | [Cardboard Box 01 by Rahul Chaudhary](https://polyhaven.com/a/cardboard_box_01), [CC0](https://polyhaven.com/license) | 1K glTF cartons in the supermarket stock area |
| `assets/props/long_life_food/` | [Long Life Food by Mia Pecina Zorko](https://polyhaven.com/a/long_life_food), [CC0](https://polyhaven.com/license) | 1K glTF grocery set, instanced across the food shelf |
| `assets/materials/polyhaven_concrete_wall_003/diff.jpg` and `nor_gl.jpg` | [Concrete Wall 003 by Poly Haven](https://polyhaven.com/a/concrete_wall_003), [CC0](https://polyhaven.com/license) | 1K diffuse and OpenGL normal maps, renamed on import and tinted in Godot for hero façades |
| `assets/audio/swale.ogg` | [Swale by Ksd5 / Siddharth Patil](https://commons.wikimedia.org/wiki/File:Swale.ogg), [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Original field recording, looped at the drainage channel in Godot |

Source review 2027-01-01. These assets are redistributed with the project. The audio is a water trickle, and its mix and loop point still need listening review. Hero geometry and other materials remain procedural prototypes.


The environment and character prototypes use procedural geometry, with sourced surfaces and audio listed above. Street surface maps are generated offline by `tools/generate_street_materials.py`.

| Asset family | Source | Notes |
|---|---|---|
| Kijani Ward buildings | Procedural BoxMesh + material palette | Original modular silhouettes; collision on building bodies |
| Road, curb, sidewalk and façades | Procedural meshes and generated PNG color/normal maps | Original seamless asphalt and concrete maps, 256 × 256 |
| Trees | CylinderMesh + PrismMesh | Low-poly, no texture dependency |
| Market stalls | BoxMesh parts | Original prop silhouettes |
| Vehicles | BoxMesh + CylinderMesh wheels | Static scenery, not drivable in this slice |
| Radio station interior | Static box walls, desk, antenna and labels | Walkable interior with open entry |
| Imani | `scripts/human_visual.gd` | Original articulated procedural prototype with walking animation |
| Mara and Kito | `scripts/human_visual.gd` | Original procedural figures with individual clothing colors |
| The Recalled | Capsule/sphere meshes | Basic infected prototype |
| UI | Native Godot Control nodes | No external UI assets |
| Icon | `icon.svg` | Original geometric signal icon |

No third-party movie stills, logos, soundtrack, character designs, or game assets are included. Before expanding the visual scope, replace prototype figures with original rigged characters and hand-authored or properly licensed modular assets.
