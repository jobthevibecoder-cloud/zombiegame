# SIREN ZERO — Milestones

Use [context](context.md) for intent and [progress](progress.md) for current evidence. Milestone IDs are stable. Scope and gates below are proposed production criteria until reviewed. A milestone closes when its gates have evidence and the user has reviewed visual work.

## Studio process
1. Select one small slice from the next eligible milestone. Record its goal, dependencies, acceptance checks and asset sources before implementation.
2. Implement on a clean working tree, preserving user changes. Reuse licensed components after checking terms and target compatibility.
3. Run relevant Godot, automated and browser checks. Record commands, results, commit and workflow links in progress.md. Keep failures and unverified work visible.
4. Request visual feedback for art changes. Record decisions and update context.md if canon changes.
5. Commit reviewed changes and confirm deployment separately. Replan new ideas through a milestone change with scope and dependency impacts.

## M0 — Production baseline
**Status** In place, maintained continuously. **Depends on** None.
- Maintain context, milestones, progress and asset register.
- Keep reproducible Godot and Web export checks plus deployment evidence.
- Gate: clean checkout can run the documented checks and the current release has a recorded result.

## M1 — Kijani playable opening
**Status** Technical gates passed. Visual review remains open. **Depends on** M0.
- Deliver walking, camera, jump, touch controls, restart and save recovery.
- Connect the bus wake-up, food hint, supermarket and home choice, family note and shelter lead.
- Make key entrances traversable and supplies finite and persistent.
- Gate: desktop and emulated touch journeys reach both destinations, read the note, save and reload, and restart safely. Confirm the release deployment and user visual review.

## M2 — Kijani art and sound
**Status** In progress. **Depends on** M1.
- Source a small licensed material and prop set. Build one representative market street and one polished interior.
- Replace placeholder people with proportionate rigged characters and readable movement.
- Add spatial ambience, footsteps, radio audio and restrained lighting. Trial baked lightmaps and reflection probes.
- Gate: user approves a representative scene, asset attribution is recorded, Web builds render correctly and measured cost fits the agreed profile.

## M3 — Survival and family story
**Status** Planned. **Depends on** M1; art may proceed alongside.
- Complete shelter and follow-on family clues, trust and consequence flags, and multiple family outcomes.
- Expand slow resource pressure, safe shelter recovery and consistent saves.
- Gate: at least two distinct decision paths produce different immediate and later outcomes after reload. Test recovery and resource balance through a complete chapter.

## M4 — Regional exploration
**Status** Planned. **Depends on** M1 and stable persistence from M3.
- Add a second distinct region with its own story, named atlas entries and story/exploration access.
- Prototype chunk loading, navigation and persistent district state. Evaluate optional terrain, roads or map data with license and Web checks.
- Gate: travel out and back preserves state, no loading gaps block movement, and atlas displays the whole country without lock markers.

## M5 — Living world
**Status** Planned. **Depends on** M3 and M4.
- Add slow time progression, weather, spatial audio and sensory infected behavior with readable clues.
- Trial nearby navigation regions and distant instanced animation; budget simulation around the player.
- Gate: deterministic scenarios demonstrate sound response, navigation and changing conditions. Profile crowded scenes on target devices before increasing density.

## M6 — Vehicles and logistics
**Status** Planned for evaluation. **Depends on** M4 and M5.
- Prototype one locally appropriate drivable vehicle, entry/exit, fuel and storage.
- Evaluate road and weather interactions and persistent vehicle state. Expand the fleet only after the prototype meets its budget.
- Gate: a repeatable route, save/reload and touch controls work; user approves handling and visual fit.

## M7 — Release readiness
**Status** Planned. **Depends on** all selected release scope.
- Finish accessibility settings, device performance tuning, credits, packaging and regression coverage.
- Test target browsers and real low-end hardware, with recorded frame times, memory and loading measurements.
- Gate: agreed performance budgets and critical journey tests pass, visual review is complete, release artifacts and deployment are verified.

## Blueprint coverage
| Research topic | Milestone |
|---|---|
| Terrain, roads and optional map ingestion | M4 |
| Modular interiors and environmental instancing | M2, M4 |
| Navigation streaming and distant crowds | M5 |
| Sensory behavior and spatial audio | M5, M2 |
| Vehicles, fuel and storage | M6 |
| Day/night and weather | M5 |
| Rendering and device measurement | M2, M7 |

## Change control
Keep a new idea in the relevant milestone until its scope is approved. Record why it matters, what it replaces or delays, and its acceptance test. Set device-specific performance budgets after baseline measurements. Unmeasured targets remain proposals.
