# SIREN ZERO — Project progress

**Updated** 2027-01-02
**Baseline** Godot 4.8, browser-first Compatibility build
**Current milestone** [M2 — Kijani art and sound](milestones.md)
**Creative reference** [context.md](context.md)

## Current evidence

| Area | Implementation | Verification |
|---|---|---|
| Movement and camera | Walking, sprinting, 360-degree look, wall avoidance and grounded jump with touch control | Godot checks and [Web run](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53183086427) passed |
| Kijani access | Roadside entrances, walkable supermarket and furnished homes | Local navigation checks and Web gameplay checks passed |
| Supplies and story | Finite supermarket searches, home note and shelter lead, save-state foundations | Godot progression and Web gameplay checks passed; full family outcomes remain planned |
| Restart | Restores last checkpoint or starts a new game without a save | Godot and browser restart checks passed |
| Web delivery | Release and debug exports, packaged release and Pages deployment | Web export, browser startup, desktop and emulated touch checks and Pages deployment succeeded in the [workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53183086427) |
| Visual production | Procedural environment, dusk lighting and placeholder characters | Hero plaster scan, façade and market details implemented; final art and visual approval remain open |
| World simulation | Prototype infected, events, survival stats and map foundations | Partial; regional travel, persistent branching outcomes and large-scale simulation remain planned |
| Performance | Quality profiles and lightweight rendering foundations | Real low-end PC and mobile benchmarks remain unverified |

**Playable build** [Open SIREN ZERO](https://jobthevibecoder-cloud.github.io/zombiegame/)
**Verified code commit** `944b589ec5c6c16085a724950b4102611b48c764`

## M2 — First art slice

Integrated CC0 scanned plaster on the four hero façades, added cornices and canopy details, refined the market interior and placed a spatial water recording at the drainage channel. Sources and modifications are recorded in [the asset register](docs/ASSET_REGISTER.md).

Godot 4.8 headless startup and six scene checks passed locally, including the new material, quality-profile and audio-resource check. Headless playback is disabled. [Web workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53186473829) passed Web export, desktop and emulated touch gameplay, release startup and Pages deployment for code commit `7d64927`. Real audio listening, visual review, device profiling, rigged characters and baked-lighting trials remain open.

## M2 — Grocery asset integration

Integrated the CC0 Long Life Food glTF set into the searchable food aisle and added two sourced stock cartons with collision. Each model part is batched with MultiMesh, with fewer instances on the Low profile. Local Godot art, market persistence and jump/home checks passed. The [grocery Web workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53188507908) passed browser QA and deployment. A single one-shot reflection probe is enabled on High only, with a 128-pixel capture setting. Its visual appearance and GPU cost remain unverified. The [carton and probe Web workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53189265307) passed browser QA and deployment. The High probe is covered by a headless property check.

## M2 — Browser measurement

Added optional desktop and emulated-mobile animation callback cadence sampling to gameplay QA reports. These samples describe browser callback timing on the test runner and do not establish GPU time or real-device performance. Python compilation, eight static checks and 29 unit tests passed locally. The [timing workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53190010771) passed and deployed. Its software-rendered desktop sample contained only four callbacks with a 466.6 ms median, so the result is a warning and needs real-device confirmation.

## M2 — Movement audio

Added two CC0 concrete footstep effects, alternating with slight pitch variation during grounded movement. A headless cadence test passed along with art, market and jump/home checks. Actual audio mix and browser playback still need review.

## M2 — Web rendering trial

Reduced Low-profile Web 3D scale to 0.60 while retaining full-resolution UI. Added draw-call, primitive and video-memory counters to debug browser QA. Local Godot scene checks and 29 Python tests passed. Web verification of this trial is pending.

## Next slice
Review the hero street and supermarket in the deployed build. Source a suitable licensed rigged character and trial lighting on a representative scene before expanding the art pass.

## Evidence and status rules
Use implemented, tested and planned separately. Record the commit, test environment and result for each check. Emulated touch coverage does not establish real-device performance. User visual approval remains open. Older entries below describe the state at their original dates.

## Historical development log


**Last updated:** 2027-01-01  
**Repository:** https://github.com/jobthevibecoder-cloud/zombiegame  
**Engine:** Godot 4.8  
**Primary release target:** Browser (single-threaded Web export), intended for itch.io  
**Current phase:** Web-first vertical slice and visual upgrade

## Current milestone status

The source has been recovered and published. The Web workflow at commit `efa0969` passed Godot import, release and QA export, desktop movement and save/reload, emulated mobile joystick and camera, and release startup. The surface, batching and human-visual pass at commit `90d450a` passed local Godot and Python checks and the [Web workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53168123403). Desktop movement, save/reload, mobile joystick and camera, and release startup passed with no JavaScript errors. The next frontage-detail pass awaits verification.

## Vision

Create an original 3D zombie-survival game set in Mawimbi. The game should feel grounded and immersive, with realistic coastal-city environments, believable human proportions, detailed PBR materials, cinematic lighting and atmospheric depth. Use selective neon cyan, teal, magenta, red and amber accents with restrained 1980s/1990s radio and CRT nostalgia. Avoid low-poly/cartoon final art and avoid making the whole city generic cyberpunk.

The game must prioritize performance for low-end PCs and mobile devices without losing its visual identity. The user's role is visual review and feedback; development, code, technical QA and performance work are handled by the development process.

## Current playable foundation

- Godot 4.8 project using the Compatibility renderer.
- Kijani Ward starter environment and third-person player movement.
- Player camera, basic melee/combat prototype and infected prototype.
- Interactable props and survivor encounters.
- Mission HUD, pause menu, settings and save flow.
- Branching radio/event encounter with player choices.
- World, character, mission and dynamic-event data.
- Responsive HUD and mobile touch controls: virtual joystick, touch camera, sprint, attack and interaction.
- Low, Balanced and High graphics profiles; browser build defaults to Low.
- Web export configuration and Autopilot QA bridge/scenario definitions.
- First three of eight main mission flows implemented; remaining mission flows are planned, not complete.

## Approved visual direction

**Realistic 3D + neon-retro nostalgia.**

- Realistic coastal architecture, street layouts and environmental storytelling.
- Detailed concrete, asphalt, rust, glass, fabric, vegetation and weathering.
- Natural character proportions, detailed clothing and convincing animation.
- Cinematic motivated lighting, atmospheric haze and believable day/night mood.
- Neon signage and practical light sources used selectively, not everywhere.
- Nostalgic radio/CRT-inspired interface details while preserving readability.
- Maintain the movement, exploration and encounter feel of the first playable prototype.

## Current development milestone

Build one complete **Kijani Ward hero street** before expanding the wider district. It should demonstrate the final visual target and the core gameplay loop together: traversal, interaction, survivor encounter, infected threat, combat, mission progression, save/load and performance settings.

After the hero street is visually and technically validated, expand into connected blocks and then additional districts. Do not expand the map before the quality bar is established.

## User testing responsibilities

The user reviews visual quality only. When a genuine review build is ready, provide a browser link and ask for feedback on a clearly identified scene:

- Realism and material quality.
- Lighting, atmosphere and time-of-day mood.
- Neon colour balance and nostalgic styling.
- Character proportions, clothing and animation.
- Environmental composition and density.
- Camera feel and visual readability.
- HUD appearance and legibility.

Do not ask the user to debug code or run technical test procedures unless absolutely necessary.

## Technical QA responsibilities

- Godot 4.8 project import and GDScript parse validation.
- Web export and browser startup.
- Desktop keyboard/mouse and mobile touch input.
- Mission/event state transitions.
- Save and reload, including browser persistence.
- Browser console and runtime error checks.
- Performance profiling on representative low-end hardware.
- Memory, draw-call, texture and asset-size budgets.
- Regression tests after each significant change.
- Capture screenshots, logs and test reports as evidence.

## Performance strategy

- Godot Compatibility renderer and single-threaded Web export.
- Baked lighting where appropriate; selective dynamic lights and shadows.
- LODs, occlusion/culling and sensible view distances.
- Texture compression and resolution budgets.
- Stream or activate world sectors based on player proximity.
- Limit active AI simulation at distance.
- Responsive controls and scalable rendering resolution.
- Preserve art direction through composition, materials and lighting efficiency rather than expensive effects.

## Verified and unverified status

### User-observed
- User reported that the first playable web test allowed movement and that the scenes looked good.
- User supplied a gameplay recording showing third-person street traversal, mission HUD, a branching radio encounter, approaches to survivors/props and pause/save UI.
- User reported a Godot 4.8 HUD parse error involving get_viewport_rect(); a hotfix was provided using get_viewport().get_visible_rect().size.

### Previously reported source-level checks
- 8 static validation groups.
- 28 Python tests and 84 subtests on the 0.5.3 baseline.
- These counts do not prove that the current hero-street changes pass or that the game runs in Godot.

### Not yet verified
- Latest full-project Godot 4.8 import and parser pass.
- Latest Web export.
- Automated Chromium gameplay tests against the exported build.
- Mobile browser/device compatibility.
- Save/reload in the exported browser build.
- Performance and memory measurements on low-end PC and mobile devices.
- itch.io upload and public release.

Never report these as passed until the relevant test has actually run and evidence has been retained.

## GitHub status

The repository is https://github.com/jobthevibecoder-cloud/zombiegame. The initial progress document was pushed to the main branch in commit 02aeef5. The full game source has **not yet been confirmed as pushed**. Do not claim the repository is fully populated or that a clone/build has succeeded until verified.

## Next actions

1. Inspect the existing repository and preserve its history.
2. Transfer the complete current Godot project into the repository.
3. Read and follow the supplied Godot Autopilot skill and keep this file updated at each milestone.
4. Review and test hero-street asset and gameplay changes.
5. Run Godot 4.8 headless import/parser validation.
6. Export the single-threaded Web build and run browser QA.
7. Fix runtime defects and repeat regression tests.
8. Provide a real browser review build for visual feedback.
9. Iterate Kijani Ward hero street until it meets the approved visual target.
10. Expand the district only after the hero street meets the quality and performance gates.

## Working rules

- Work in small, traceable milestones.
- Do not replace the user's preferred realistic neon-retro direction with low-poly art.
- Do not claim tests, exports, desktop control, repository pushes or visual results that have not actually occurred.
- Keep progress.md accurate: distinguish implemented, tested, partially tested and planned work.
- Preserve existing working gameplay while upgrading visuals and performance.


## Local recovery and Kijani frontage milestone — 2027-01-01

The GitHub main branch contained only this progress document when inspected. Recovered the local `SIREN_ZERO_WebFirst_0.5.2-hotfix.zip` source into a fresh workspace directory. The archive predates the hero-street work described above, whose source was not available in the repository. Its original progress history is preserved in `docs/PROGRESS_0_5_2.md`.

### Implemented
- Added street-facing shop signs, canopies and framed upper-floor windows to four central Kijani buildings. Cyan and magenta emissive accents are limited to the signs.
- Corrected roof placement and removed duplicate coplanar window geometry.
- Preserved existing gameplay systems and graphics profiles.

### Tested
- Godot 4.8 stable headless editor import and startup completed with no script errors after correcting an inferred-type parse error. Logs were retained in the local workspace.
- Static validation passed 8 groups. Python unittest passed all 28 tests after setting TEMP and TMP to a workspace directory.

### Unverified and blocked
- Web release export was attempted and failed because the matching Godot 4.8 single-threaded Web export templates were absent. Browser gameplay, persistence and mobile tests remain unrun.
- The frontage has not received human visual review or representative hardware performance measurements. It is an incremental procedural pass. Realistic PBR materials, detailed character art, and the complete hero-street quality gate remain unfinished.
- No representative low-end or mobile hardware benchmark has been performed in this session.

### Browser QA follow-up — 2027-01-01

GitHub Actions Web export produced a release package and QA build. The Chromium gameplay run failed at fresh start because the departing player remained in the player group until deferred deletion. Removed that player from the group before queueing deletion and added a source regression test. Browser rerun is pending. The failed run did not complete movement, persistence or mobile checks.

The player-group fix passed 29 Python tests, eight static checks and headless startup. The second Chromium run timed out without identifying the wait. Added condition and snapshot diagnostics for the next run.

Chromium diagnostics isolated the timeout to save existence after page reload. The save existed before reload. Added a Web filesystem sync request after the final save rename. Browser persistence remains unverified until the next run.

The explicit filesystem sync did not fix the Chromium reload failure. Added a Web-only browser-storage copy after successful saves, with fallback loading and clearing on new game. Native saves retain the existing file flow. Browser verification is pending.

The Web storage fallback passed desktop Chromium save/reload and Continue. Mobile startup timed out with the desktop WebGL context still open. The runner now closes the desktop context before mobile QA and reports canvas dimensions on timeout. Mobile verification remains pending.

The mobile Chromium run reached gameplay but joystick input did not move the player. Touch routing now uses viewport-to-control coordinates, and the browser test uses the reported joystick center with an Android user agent. Godot 4.8 import/startup and 29 Python tests passed after correcting GDScript type annotations. Browser rerun is pending.

### Surface and character prototype pass — 2027-01-01

Added original seamless asphalt/concrete color and normal maps, generated by a reproducible Python script. Shared static decorative boxes now use sector-based MultiMeshes. Low quality disables surface normal maps. Added an articulated procedural human visual for Imani, Mara and Kito, with walking animation for the player. The infected retain their previous prototype visuals.

Godot 4.8 headless import/startup, eight static validation groups and 29 Python tests passed locally. Web and visual checks for this pass remain pending. The geometry and character art are prototypes, and representative low-end hardware has not been benchmarked.

### Street frontage detail pass — 2027-01-01

Added shop glazing, doors, canopy supports, rain pipes, balconies, paving joints, drains and a crossing to the central street. Two selective practical lights run on Balanced and High. Godot 4.8 headless import and startup, eight static checks and 29 Python tests passed. The [Web workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53168964573) passed release and QA export, desktop movement and save/reload, emulated mobile joystick and camera, and release startup.

### Design interview — 2027-01-01

Recorded the user’s direction for an uncertain apocalypse, coastal market setting, combined survival pressures, immediate and delayed consequences, shelter/save recovery, an ordinary new protagonist, trust-dependent choices and environmental danger cues in `docs/world_bible.md`. The protagonist’s background and further details remain under discussion. Gameplay implementation is unchanged.

### Opening design decisions — 2027-01-01

The interview established Job, a university student, as the new protagonist. The opening begins after a strike devastates the district. Job searches for his separated household, choosing between home and supplies, then follows a handwritten shelter clue. The country map, regional travel and branching family outcomes are planned. See `docs/world_bible.md` for the agreed direction. These story changes are not yet implemented.

### Job opening prototype — 2027-01-01

Implemented Job’s optional home and supermarket routes, the handwritten shelter note, and a first shelter clue. Roofline Radio serves as the prototype shelter and points toward Old Port. Added a player-centered street map and a schematic country atlas. The atlas uses existing district names and provisional geography. Regional travel and branching household outcomes remain planned.

Godot 4.8 headless import, startup and the opening progression test passed locally, along with eight static checks and 29 Python tests. The [Web workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53172090798) passed Godot import, opening progression, release and QA exports, desktop and emulated mobile browser gameplay, and release startup. The [validation workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53172090684) also passed. Visual quality and low-end device performance still require review.

### Cinematic street and Web deployment — 2027-01-01

Next milestones are a readable live 3D title view, a dusk street treatment, verified browser export and automatic GitHub Pages deployment. Follow-up work includes authored building assets, richer interiors and measured device performance.

Implemented a fixed street-view menu camera, dusk sky and fog colors, cyan and magenta practical lighting, and lightweight textured reflection patches. The Web renderer remains Compatibility. The Pages job deploys the release only after Web QA succeeds. Godot 4.8 headless import, startup and opening progression passed after the final adjustments. Eight static checks and 29 Python tests passed. The [Web workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53174210255) passed export, desktop and emulated mobile gameplay, and release startup. GitHub Pages initially blocked site creation. After selecting GitHub Actions as the Pages source, the deployment rerun succeeded. The [live game](https://jobthevibecoder-cloud.github.io/zombiegame/) loaded its 3D title menu in the in-app browser.

### Restart fix — 2027-01-01

Prevented repeated game-over signals and overlays. Restart now runs after the button callback, releases the old district and restores the last save without overwriting it on death. Without a save, it starts a new game. Older zero-health saves recover at the starting point.

Godot 4.8 import and the isolated restart checkpoint test passed locally, along with eight static checks and 29 Python tests. The browser test clicked the actual restart button and verified checkpoint restoration. The [Web workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53176477405) passed and deployed to GitHub Pages.

### Camera and building access fix — 2027-01-01

Added unrestricted horizontal camera rotation, arrow-key and right-drag look alternatives, corrected movement orientation, and camera wall avoidance. Roadside buildings now have open entrances. Lowered interior thresholds and removed raised road-edge collision.

Godot 4.8 collision tests walked from the road into the supermarket, home and another shop. The full-turn camera test passed. The [Web workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53177945350) passed browser rotation, restart and gameplay checks and deployed to GitHub Pages.

### Interactive supermarket — 2027-01-01

Added food, water and back-stock fixtures with removable products, aisle labels, a checkout, ceiling fixtures and tile details. Searches use contextual prompts, grant finite supplies and persist their searched state in saves. Older supermarket searches remain respected.

Godot 4.8 search, depletion, save restoration, entrance navigation and restart tests passed locally. Eight static checks and 29 Python tests passed. The [Web workflow](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53180055250) passed browser shelf searches, depletion, restart, desktop and emulated mobile gameplay, and deployed to GitHub Pages. Shelf geometry uses batched meshes to reduce draw calls.

### Jumping and furnished residences — 2027-01-01

Added grounded jumping with a short input buffer, edge grace and stamina cost. Space and the mobile JUMP button share the same action. Furnished Job’s living room and bedroom with a partition doorway, sofa, kitchen, bed, desk, radio and family photograph. Two additional residences have furniture.

Godot 4.8 tests passed for jumping, landing, no midair double jump, walking through the home and reading the family note. Supermarket and restart tests also passed. Browser keyboard and touch checks and deployment are pending.

## 2027-01-02 — Codex handoff reconciliation

The latest reported repository work was inspected against the GitHub commit history. The default branch head is `b77cd7ddbd9d0705063027db4a3b89e60cc38c19` (message: reduce Low Web render scale and record renderer metrics). The two workflows associated with that commit completed successfully: SIREN ZERO validation and SIREN ZERO Web build. This confirms the latest changes described below are pushed and CI workflows succeeded; it does not establish real-device performance.

### Latest pushed work

- Grocery models and stock cartons are integrated into the supermarket.
- Two CC0 concrete footstep effects are connected to grounded movement, alternating with slight pitch variation.
- Browser QA reports optional desktop and emulated-mobile animation callback cadence.
- Debug QA telemetry records draw calls, primitive counts and video-memory counters.
- Low-profile Web 3D render scale was reduced to 0.60 while the UI remains full resolution.
- The Web validation and Web build workflows for the latest commit completed successfully.

### Interpretation of performance evidence

The software-rendered browser sample previously recorded only four callbacks with a 466.6 ms median. This is a test-runner/browser callback observation, not a GPU frame-time measurement and not a representative real-device benchmark. Treat it as a warning that needs investigation on actual integrated-GPU hardware. Emulated mobile tests are not substitutes for physical phones.

### Next production slice

1. Review the current deployed hero street and supermarket visually, capturing comparable desktop screenshots.
2. Inspect the latest browser performance evidence and verify the meaning/units of each renderer counter.
3. Source and license-check a suitable rigged realistic human character; record provenance and permitted use in the asset register.
4. Trial a low-cost lighting setup on one representative hero-street scene and compare visual quality, draw calls and memory.
5. Run regression browser QA after each integration.
6. Do not expand the map until the hero street meets the approved realistic 3D + restrained neon-retro visual target.

### User review boundary

The user reviews visual quality and creative direction only. Ask for feedback when there is a meaningful new visual build; do not ask the user to diagnose scripts, inspect logs or perform technical QA.
### Documentation reconciliation commits

- `4d7cb66`: recorded the Jan 2 handoff, latest pushed gameplay/audio/rendering work, CI evidence and next production slice.
- `c847dc5`: corrected README claims that the Web export and browser QA had not yet run.
- `70a6beb`: updated the Low profile to 0.60 and documented the limitations of callback-cadence and renderer-counter evidence.

These are documentation-only commits after the gameplay commit `b77cd7d`; they do not claim new gameplay or art implementation.

## 2027-01-02 — Active production handoff

The user is currently reviewing the deployed GitHub Pages build locally for visual/gameplay feedback. The review target is the currently deployed build, not an uncommitted local build. No additional user-side setup is required for this review.

### Production focus: M2 hero-street art validation

The next implementation slice remains intentionally narrow: improve one representative Kijani Ward street and its adjacent supermarket frontage before expanding the map. The approved target is realistic 3D coastal-city materials and architecture with restrained neon-retro accents; the existing low-poly blockout is not the final art direction.

### Work sequence

1. Establish a repeatable screenshot route and capture baseline views from the deployed build (street approach, supermarket frontage/interior, survivor interaction).
2. Audit existing procedural human visual implementation and scene instancing before selecting a replacement character asset.
3. Select one original or explicitly licensed rigged human asset with a license permitting redistribution in the game; record source, author, license, modifications and file hashes in the asset register.
4. Integrate one character as a visual pilot, preserving existing interaction and animation hooks. Do not replace all survivors at once.
5. Build a small modular façade/material kit for the hero street, using texture atlases or shared materials and bounded texture sizes.
6. Trial a baked/static lighting composition with a small number of motivated neon practicals. Avoid expensive real-time shadow-casting lights on every sign.
7. Run the existing Godot import, Web export, browser traversal, interaction, save/reload and emulated-touch workflows.
8. Publish a review deployment only after CI passes; ask the user for visual feedback on named views.

### Current constraints and honesty

The latest known pushed gameplay commit is `b77cd7ddbd9d0705063027db4a3b89e60cc38c19`; follow-up documentation commits reconcile the README and performance notes. The latest verified workflow evidence is recorded above and in the linked GitHub Actions runs. This session has not inspected an actual local working tree or run Godot on the user's PC. Do not imply that unpushed local changes have been recovered or that new 3D assets have been integrated. The GitHub Pages build is suitable for the user's ongoing visual review, but it is not yet certified for real low-end hardware or physical mobile devices.


## 2027-01-02 — Survivor visual pilot refinement

### Implemented
- Refined the original procedural human visual in `scripts/human_visual.gd`: added small eye whites and pupils, brows, ears, nose and mouth, plus a layered collar/torso panel and restrained garment seam details.
- Kept the existing articulated limb pivots, animation API, outfit palette inputs and lightweight shared sphere mesh approach. No imported character asset or external license dependency was introduced.

### Validation status
- Change committed to `main` as `573dd963ac1a168a089e71dbf3e97e025b2939a6`.
- The commit has just been pushed; its GitHub Actions workflow run has not yet appeared in the run lookup. Godot import, scene startup, browser export, gameplay QA and visual appearance are therefore **pending**, not passed.
- This is a modest procedural character-detail pass, not a replacement for a realistic rigged character asset. It needs in-game visual review before being accepted.


### Regression coverage added
- Extended `tests/art_slice_test.gd` to instantiate/configure the survivor visual, assert the expected detail-node floor and both articulated arm/leg pivot sets, and execute an animation tick.
- Test source committed as `6a7f60fb8a3e68ae191eea1c5bcbe800c4ab376f`. CI is still the authority for parser and runtime validation; the result is pending.


## 2027-01-02 — Isolated hero-street visual production branch

### Branch discipline
- Created `feature/hero-street-visuals-2027-01-02` from main at `232fc5f060682dc708531e6a0dd462422a209103`.
- All work in this production slice is isolated on that branch. It has not been merged into main and does not replace the live Pages deployment.
- Enabled the Web build workflow for `feature/**` branches. The Pages deployment job remains restricted to main.

### Implemented on the feature branch
- Expanded the hero-frontage procedural architecture with corner pilasters, horizontal string courses, balcony corbels and lower rain-pipe offsets.
- Added upper-floor window recesses, lintels, deeper sills, jambs, transoms, central mullions, selected painted shutters and planters.
- Added rooftop utility water tanks to two landmark buildings to reinforce the coastal mixed-use setting.
- Routed all added small box details through the existing sector-based MultiMesh batching system; no new collision bodies were introduced for decorative pieces.
- Extended the art-slice test to require at least ten detailed upper-floor window assemblies and confirm visual batches are flushed.

### Feature branch commits
- `21a0a10` — layered architectural detail on hero street façades.
- `96e8c21` — art-slice test coverage for façade detail and batching.
- `d0c3e58` — enable Web QA for feature branches.

### Verification status
- The feature-branch workflow configuration has been pushed. CI execution and visual appearance remain pending; do not merge until validation, Godot 4.8 import, Web export, browser QA and visual review have been checked.
- This is a procedural architecture refinement, not yet the final realistic-asset pass. The character models remain procedural prototypes; source/license review and a realistic rigged-character pilot are still open.
- Do not merge this branch until the user approves the visual review build and the full required checks pass.


### Hero-street façade pilot — branch update

- Added four-frontage architectural layers: corner pilasters, plinths/caps, horizontal string courses, recessed upper windows, deeper lintels/sills/jambs, transoms, mullions, painted partial shutters, selected planter boxes, balcony corbels and rainwater offsets.
- Added two compact wall-mounted condenser units per frontage, including vent slats, mounting feet and drain runs; added electrical meter housings, display windows, labels, conduit and cable runs.
- Added cylindrical rooftop water tanks with steel bands to the Kijani Repair and Job Home buildings.
- All small box-shaped trim and utility details use the existing sector MultiMesh batching path; decorative details do not add collision bodies.
- The art-slice test now checks the façade detail counters, tank count/mesh type, batching flush and the existing survivor articulation.

### Tank regression correction
- The Web workflow on commit `f5833ed` exposed a faulty test lookup: the tank nodes were being constructed, but the test's recursive child lookup returned none. The world generator now retains explicit references to the two created tank MeshInstances and the test checks those references directly.
- The failing run's prior steps had passed Godot import, headless startup, opening/restart/navigation/supermarket/footstep tests. The hero art test then failed only at the tank lookup assertion; later Web export and browser steps were skipped.
- The explicit-reference correction is committed in `15e8f7a` and `edb079d`. Validation and Web build runs for the latest commit are queued; do not mark the correction passed until those runs complete.


## 2027-01-02 — Hero street, rigged Job pilot and browser release gate

### Production branch
- Branch: `feature/hero-street-visuals-2027-01-02`.
- Verified feature head before merge review: `1f89b3fc16ad41618383c40c1d104b0c112d229d`.
- The branch was created from `main` at `232fc5f060682dc708531e6a0dd462422a209103`; at the time of this entry, it is 56 commits ahead and 0 behind. No merge had yet been performed.
- Work remains isolated until the user-requested merge. The Pages deployment workflow is restricted to `main`.

### Implemented
- Built out the Kijani hero block: layered façade trims and recessed window assemblies, shutters, selected planters, balconies, service tanks, paired AC condensers, electrical meters and conduit/cable runs.
- Replaced the stack-of-prisms tree crowns with tapered trunks, batched branches and paired MultiMesh foliage groups; added the coastal timber pole, transformer, insulator and sagged utility-wire network.
- Improved the procedural player and infected character prototypes with articulated hands/arms/legs, garment wear details and multiple infected palettes.
- Added a CC BY 4.0 rigged character pilot for Job from [Base Bodies by vinish.dev](https://vinish.dev/free-3d-models/base-bodies). The GLB is fetched during CI rather than committed; `tools/fetch_character_pilot.py` validates the GLB header, rig, required animation names and triangle budget, writes SHA-256 and a JSON provenance report. The old procedural player visual remains the fallback. Required in-game attribution is available from the menu's **Credits & Licences** page.
- Added art-slice regression coverage for the new environment batches, infected model and rigged player animation selection; added asset-fetcher/attribution contract tests.

### Latest verified CI evidence
- Web workflow run: [53243290002](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53243290002) on `1f89b3fc16ad41618383c40c1d104b0c112d229d` — **SUCCESS**.
- All steps passed: Python/static contracts, Godot 4.8 checksum-verified import, licensed pilot fetch/audit, Godot headless startup, mission progression, restart, roadside navigation, supermarket searches, grounded footsteps, hero art/spatial audio, jumping/furnished homes, release/debug Web exports, itch.io ZIP packaging, Chromium desktop/mobile gameplay QA, and release browser-startup smoke.
- Uploaded artifact: `SIREN_ZERO_web_html5`, artifact ID `18442883994`, 49,785,981 bytes; includes the release ZIP/checksum, browser QA screenshots/JSON and character pilot audit. Retention expires 2027-02-01.
- The Pages upload/deploy steps were correctly skipped for the feature branch. The live Pages build still came from `main` at this point.

### Remaining after merge request
1. Open and merge a pull request into `main` after the successful branch checks.
2. Verify the `main` Web workflow and GitHub Pages deployment on the merge commit.
3. Browser-test the deployed Pages URL, not only the branch export: check initial load, start/play, movement and camera, HUD, interaction, save/reload and mobile-emulated touch. Keep screenshots/evidence and distinguish CI Chromium checks from physical-device performance.
4. Offer the deployed build for the user's own visual review. The current character is a pilot with a plain base-layer outfit; it is not the final Job outfit, and Mara/Kito remain procedural. Hero-street details are still a high-quality procedural pass, not the final complete authored asset set.

### Current limitations
- No local Godot run or user's hardware inspection has been performed. GitHub-hosted Godot and Chromium results do not certify FPS on the user's laptop or physical mobile devices.
- The CC BY 4.0 pilot is currently for Job only; don't replicate it across NPCs until art direction, cloth fit, triangle/skinning cost and on-device performance are reviewed.
- Keep the main Pages deployment as the only public URL; don't describe the feature branch artifact as already live.


## 2027-01-02 — Main merge, production browser QA and Pages deployment

### Merge and deployment
- Pull request [#1](https://github.com/jobthevibecoder-cloud/zombiegame/pull/1) was merged on 2027-01-02 at 03:55:50 UTC using a merge commit.
- Main merge commit: `c8364d27bf62ee188da67b388f5e1565c4b7ae95`.
- The public Pages deployment completed successfully from main through [Web workflow run 53244917191](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53244917191).
- Public browser build: https://jobthevibecoder-cloud.github.io/zombiegame/

### Post-merge checks — main
- [Validation run 53244917335](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53244917335) — **SUCCESS**: static/Python contracts and Godot 4.8 headless import.
- [Web/Pages run 53244917191](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53244917191) — **SUCCESS**: licensed pilot fetch/audit, Godot import/startup, mission progression, restart, navigation, supermarket, footsteps, hero art and spatial audio, jumping/furnished homes, release/debug exports, itch.io packaging, Chromium desktop/mobile gameplay QA, release browser startup, Pages artifact upload and Pages deployment.
- The Chromium gameplay test on the merged main build passed. This is automated browser gameplay evidence, not a claim that every browser, phone or physical device has been tested.

### Live interactive browser session
- A separate user-visible live browser interaction against the deployed Pages URL was requested.
- It could not be started because the connected TinyFish browser-automation wallet returned a negative balance of USD -0.136. Do not claim that a separate interactive remote browser session ran. The GitHub-hosted Chromium gameplay and release-startup tests did pass.
- After the wallet is topped up, run a live pass against the public Pages URL: load/menu, start a new game, move and look, inspect HUD, interact with a game object, pause/resume and save/reload; repeat a representative touch-control pass on a mobile viewport. Record the actual screenshots and observations.

### Remaining production work
1. User visual review of the deployed build (street architecture, player model scale/orientation, HUD legibility, camera, clipping, lighting and repetition).
2. Create the final survival outfit for Job; the current imported model is a rigged base-layer pilot. Mara, Kito and crowd characters remain procedural.
3. Continue the hero street toward the approved realistic 3D direction with authored modular façade/material assets and restrained practical lighting. Current environment work is an expanded procedural slice, not a finished full-city art pass.
4. Profile actual low-end PC and physical mobile devices. GitHub-hosted CI does not certify FPS, memory use or thermal behavior on the user's hardware.
5. Publish on itch.io only after visual review, physical-device checks and the release acceptance gates.

### Production branch state
- The feature branch `feature/hero-street-visuals-2027-01-02` remains in the repository as a record of the reviewed work. Its merged changes are now on `main`; GitHub Pages serves `main`.

## 2027-01-02 — Sprint 1: world boundaries, camera collision and damage feedback

### Implementation
- Added four invisible perimeter colliders to keep the player inside the current finite Kijani Ward prototype until adjoining streets are built.
- Replaced the single third-person camera obstruction ray with five centre/edge samples. The camera now keeps a safer wall margin and returns to its full follow distance after an obstruction clears.
- Added a short 0.45-second player damage grace period to avoid stacked rapid hits, and a visible red damage flash plus HP-loss feedback connected to the player's accepted damage event.
- Added three Godot integration scenes for world-boundary ray checks, camera occlusion/recovery, and damage feedback/grace-period behaviour.
- Added Python contract checks and wired all three scenes into the Web CI workflow.

### Pull request and verified CI
- Sprint 1 branch: `feature/sprint-1-camera-survival-2027-01-02`.
- Latest branch commit: `5237caf0733c9677f94fcce749c986e0da5e3a95`.
- Pull request [#2 — Sprint 1: camera collision and survival feedback](https://github.com/jobthevibecoder-cloud/zombiegame/pull/2) is open against `main); it has not yet been merged.
- [Validation run 53248641033](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53248641033) — **SUCCESS**: Python/static contract validation and Godot 4.8 project import.
- [Web build run 53248637356](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53248637356) — **SUCCESS**: Godot headless startup and gameplay scenes, the three new regression scenes, release/debug Web exports, itch.io package creation, Chromium desktop/mobile gameplay, release browser startup and QA artifact upload.
- New Godot regressions passed: four boundary rays, camera wall pull-in/recovery, and damage cue plus hit-grace behaviour.
- Existing Godot regressions also passed: mission progression, restart, roadside navigation, supermarket search, footstep cadence, hero art/spatial audio, jumping and furnished-home checks.
- Chromium debug QA passed desktop movement, pause/resume, save creation, browser reload persistence, mission/player-position restore, checkpoint restart, jump, market search/depletion, and mobile joystick/camera-look/jump input. Browser JavaScript error list was empty.
- Browser artifact [SIREN_ZERO_web_html5, artifact 18444973665](https://github.com/jobthevibecoder-cloud/zombiegame/actions/runs/53248637356/artifacts/18444973665) — 49,763,494 bytes. Release and debug Web exports and QA screenshots/JSON are included.

### Performance caution and remaining work
- The mobile-sized Chromium run used **Chromium / SwiftShader software rendering**, not a physical mobile GPU. Its Godot snapshot reported about 7 FPS, 126.6 ms/frame, 541 draw calls, 1,362 nodes, 137,125 primitives, 56.3 MB static memory and 69.1 MB video memory. Treat this as a signal for a focused rendering/scene-complexity optimisation pass, **not** as a measured physical-phone frame rate.
- Browser callback cadence in the same CI environment is also software-renderer data and must not be presented as target-device FPS.
- The latest feature-branch workflow intentionally skipped the Pages upload because the branch is not `main`. The public Pages deployment remains on the current main build until this PR is merged and the main workflow succeeds.
- Still unverified on actual hardware: low-end Windows laptop frame time/memory, physical Android browser performance, thermal/long-session behaviour and compatibility outside Chromium.
- Still planned: authored final survivor outfit, final character/NPC art, fuller supermarket/world dressing, more complete combat/mission playtesting and the next realistic-asset pass.

### Next development milestone
1. Complete the Sprint 1 merge and verify the resulting `main` Web workflow and Pages deployment.
2. Use the next development slice for performance profiling/optimisation, especially draw-call reduction, material/shader cost, scene node count and geometry budgets.
3. Only then widen the playable neighbourhood and advance the final character/environment art pass. Keep actual-device performance claims separate from CI emulation.
