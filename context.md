# SIREN ZERO — Game context

## Purpose
This is the shared creative and production reference. Use [milestones](milestones.md) for delivery commitments and [progress](progress.md) for evidence. The older [world bible](docs/world_bible.md) contains background material. Its Imani protagonist and older opening are superseded by the Job decisions below. Review other legacy details before treating them as canon.

## Player experience
A third-person survival adventure about living through an uncertain apocalypse in a fictional East African coastal country. An ordinary person must find family, read the environment, manage scarce supplies and decide whom to trust. Exploration is free within accessible areas. Survival pressure should emerge gradually, with understandable risks and room to explore.

### Opening
Job is a university student returning home by bus. A radio reports an outbreak originating in the main county and spreading toward his town. An emergency strike devastates the district, destroying buildings and taking lives. The official broadcast gives a vague emergency explanation. The player first takes control after Job wakes near the damaged bus.

An on-screen thought suggests finding food. Show the supermarket and Job’s home as destinations on the local map. The player chooses where to walk. At home, a handwritten note names a shelter. The family has moved again when Job arrives, leaving another clue. The household was separated during evacuation. Later choices determine who Job finds and how the story ends. Exact names and later chapters remain to be authored.

### World and navigation
Mawimbi is a fictional coastal setting. Kijani Ward is the first playable district, with a coastal market, closed shops, abandoned stalls, homes and roads. Old Port and the radio shelter are candidate destinations. The atlas shows the whole fictional country with named areas and no locked markers. The minimap shows the nearby area and names. More regions become reachable through exploration and story events as production expands. No country-scale seamless simulation is promised for the first release.

### Survival and choices
- Food, water and shelter matter together. Hunger and thirst increase slowly enough to allow exploration.
- Discover danger through sounds, movement and environmental clues. Infected should sound unsettling and move unpredictably while remaining readable.
- Trust changes how risky helping strangers feels. Low trust may lead to later betrayal. Choices can have immediate and delayed consequences.
- Death returns the player to the last safe shelter or save. Save state must retain meaningful decisions and depleted supplies.
- Time advances slowly during exploration. Weather, changing conditions and distinct regional stories should alter routes and decisions over time.

## Art and sound
Aim for realistic coastal architecture, natural human proportions, cinematic lighting, worn materials and atmospheric depth. Use cyan and magenta selectively alongside warm practical lights. CRTs and radios carry a nostalgic design language. Wet roads and market details support the setting. Low-poly placeholders are temporary. Seek user visual feedback on representative scenes before expanding the art style.

## Technical direction
Godot 4.8, GDScript and a browser-first Compatibility build remain the current baseline. Keep keyboard, mouse and touch interaction available. Bake lighting where worthwhile and test the resulting lightmaps in Web exports. Forward+ can be evaluated for a separate desktop profile; its screen-space effects are not a Web baseline. Use shared materials, visibility ranges, instancing and district-sized loading where measurements justify them. Keep the low-quality profile readable.

## Reuse and sourcing
Look for existing licensed work before making bespoke assets or systems. Review the license and redistribution terms for each asset, plugin and code dependency. Record the source URL, author, license, modifications and attribution in [the asset register](docs/ASSET_REGISTER.md). Keep source files and attribution with imported assets. Never copy proprietary game assets or code without permission. Use original work for story identity and distinctive landmarks where suitable reusable material is unavailable.

Start with a small import experiment, check scale, collision, material cost and Web compatibility, then approve the asset for production. Poly Haven offers CC0 textures, HDRIs and models. OpenStreetMap is an optional reference or data source with attribution and ODbL obligations; assess derived database requirements before shipping data. Fictional layouts remain the default. Blender glTF exports are a candidate interchange format. Check plugin support for every target, especially native extensions in Web builds.

## Research decisions
The supplied blueprint is a production reference. It suggests terrain and road ingestion, modular interiors, instanced dressing, navigation streaming, distant animation, sensory AI, vehicles, weather and spatial audio. These are staged in the milestone roadmap. Its low-poly art direction and quoted capacity estimates are not adopted as targets. Terrain plugins and road connectors require a compatibility and performance trial before adoption. Prefer authored fictional layouts until a real map dataset provides a clear benefit.

### References
- [Godot renderer overview](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)
- [Godot Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)
- [Godot lightmap documentation](https://docs.godotengine.org/en/stable/classes/class_lightmapgi.html)
- [Godot 3D import formats](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html)
- [Poly Haven license](https://polyhaven.com/license)
- [OpenStreetMap copyright and license](https://www.openstreetmap.org/copyright)

Reference review dated 2027-01-01. Check exact versions and asset terms at adoption.
