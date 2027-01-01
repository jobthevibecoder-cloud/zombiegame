# Asset register

The current environment and character prototypes use original procedural geometry and materials. Street surface maps are generated offline by `tools/generate_street_materials.py`.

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
