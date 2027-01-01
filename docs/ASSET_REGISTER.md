# Asset register

All visible environment and character prototypes in version 0.2.0 are generated from Godot primitive meshes and original materials at runtime by `scripts/world_generator.gd`, `scripts/player_controller.gd`, and `scripts/infected.gd`.

| Asset family | Source | Notes |
|---|---|---|
| Kijani Ward buildings | Procedural BoxMesh + material palette | Original modular silhouettes; collision on building bodies |
| Road, curb, sidewalk | Procedural box meshes | Original grey-green coastal palette |
| Trees | CylinderMesh + PrismMesh | Low-poly, no texture dependency |
| Market stalls | BoxMesh parts | Original prop silhouettes |
| Vehicles | BoxMesh + CylinderMesh wheels | Static scenery, not drivable in this slice |
| Radio station interior | Static box walls, desk, antenna and labels | Walkable interior with open entry |
| Imani | Capsule, sphere and box meshes | Placeholder visual, not final character art |
| Mara and Kito | Capsule/sphere/box meshes | Placeholder survivor visuals |
| The Recalled | Capsule/sphere meshes | Basic infected prototype |
| UI | Native Godot Control nodes | No external UI assets |
| Icon | `icon.svg` | Original geometric signal icon |

No third-party movie stills, logos, soundtrack, character designs, or game assets are included. Before expanding the visual scope, replace prototype figures with original rigged characters and hand-authored or properly licensed modular assets.
