# DEAD RECKONING — CHANGELOG

Important project decisions, documentation updates and implementation milestones.

---

## 2026-12-18 — Creative direction and documentation baseline

### Creative direction

- Confirmed Dead Reckoning as the game title; WarLoop remains the project folder.
- Confirmed the fictional rural Soviet setting on the Eastern Front in 1943.
- Confirmed the ordinary adult male German protagonist.
- Confirmed the four-person female German squad as an intentional premise.
- Confirmed that only the protagonist normally remembers previous loops.
- Confirmed that NPC memories and temporary world state reset.
- Confirmed that relationships can develop with squadmates, Soviet characters and civilians.
- Confirmed optional, character-specific romance.

### Character direction

- Proposed Greta Müller, Lena Hoffmann, Elise Keller and Franziska Weber as initial squad concepts.
- Their names, roles and designs remain unapproved proposals.
- Legacy characters Harlan, Elias, Reyes, Vance and Marta are not approved final canon.
- Previous Blender character attempts are discarded as visual designs.
- New character concepts will be developed from scratch.

### Visual and production direction

- Established realistic, cinematic and historically grounded visual direction.
- Major character designs must be individually developed and approved.
- Reference sheets should precede production-ready modeling.
- Existing code should be audited and useful systems preserved.
- Avoid large-scale gameplay production built around temporary placeholder assets.

### Documentation

- Replaced `README_FIRST.md`.
- Reconciled `GAME_DESIGN.md`.
- Reconciled `CHARACTER_BIBLE.md`.
- Reconciled `ASSET_BIBLE.md`.
- Created `PROJECT_STATUS.md`.
- Created `CHANGELOG.md`.

---

## 2026-12-18 — Initial technical audit of supplied ZIP

### Audit source

Inspected the supplied `WarLoop.zip` archive.

This is a snapshot and may not reflect subsequent local changes.

### Project structure confirmed

- Godot project configuration declares feature version 4.7.
- Legacy README specifies Godot 4.7.2 stable.
- One main scene.
- 17 GDScript source files.
- Six gameplay/system autoloads and one development smoke-test autoload.
- Five CharacterData resources.
- Code-built world and actor spawning.

### Existing systems found

- Events.
- MetaProfile.
- GameState.
- TimeManager.
- Relationships.
- LoopManager.
- Player.
- Enemy.
- SquadMember.
- Civilian.
- CampSite.
- LootCrate.
- LevelBuilder.
- GameHUD.
- SmokeTest.

### Prototype environment

- Approximately 200 × 200 metre blockout.
- Wreckage site.
- Farmhouse and barn.
- Forest.
- Patrol routes.
- Five loot crates.
- One civilian.
- Camp site.
- Six enemies.
- Four squad members.

### Asset findings

- No `assets/` directory in the supplied archive.
- Scripts include fallback geometry when GLB assets are missing.
- Development directory contains diagnostic scripts, logs and preview images.
- Previous Blender character attempts remain discarded as visual designs.

### Technical findings

- LoopManager saves MetaProfile, resets temporary systems and reloads the main scene.
- MetaProfile stores skill XP and persistent flags.
- GameState stores temporary supplies, flags and objectives.
- Relationships stores temporary attitudes and flags.
- Knowledge persistence is only a basic meta-flag foundation.
- Existing objectives and skill progression reflect the older prototype rather than the new design.

### Test status

- Headless smoke-test script found and inspected.
- Godot executable unavailable in the audit environment.
- Runtime execution and test results remain unverified.

### Documentation

- Updated `TECHNICAL_ARCHITECTURE.md` to distinguish current implementation from proposed target architecture.
- Updated `PROJECT_STATUS.md` with the audit findings.
- Recorded the audit in this changelog.

### Next milestone

Run the existing project and smoke test in the owner's installed Godot version. Record the actual results before modifying gameplay systems.

---

## 2026-12-18 — Runtime smoke-test report and character source handoff

### Runtime verification update

- The owner reported that the headless smoke test produced `PASS` on their machine.
- The observed engine banner identified Godot 4.7.2 stable (`4.7.2.stable.official.ed1daf0bf`).
- The smoke test is designed to exit automatically with code 0 on success and code 1 on failure.
- The test modifies the persistent profile (including looting XP and the `knows_farm_patrol` flag); back up/restore the profile before repeated runs.
- This result is owner-reported, not independently rerun by this agent.

### Character source archives inspected

- Inspected `Business+girl_Blend.zip` and `Business+girl_Texture.zip`.
- Blend archive contains `business girl Final.blend` (about 244 MB); static strings indicate Character Creator-style body/face components and a `Business girl_rig` name.
- Texture archive contains 277 images: 184 JPG, 85 PNG and 8 TGA (about 228 MB uncompressed), including skin, eye, hair and clothing maps.
- The blend references unavailable absolute Windows paths; the supplied texture folder structure does not recreate those paths.
- Created `Business_Girl_Source_Bundle.zip` as a preservation/handoff package with both original directory trees and `SOURCE_ASSET_HANDOFF.md`.
- Blender was unavailable in the inspection environment. Appearance, topology, weights, facial rig, deformation, texture relinking and Godot import remain unverified.
- The model is a candidate source mesh only, not approved content and not confirmed to be the previously discussed Riya asset.

### Character direction update

- Recorded the approved-for-exploration medic visual brief in `CHARACTER_BIBLE.md`: realistic adult woman, hazel-green eyes, freckles, chestnut braid, practical worn grey-green 1943 field clothing, boots, helmet and medical satchel.
- Name, identity and final character canon remain open.
- The business outfit/accessories must be replaced for the period setting.

### Documentation updated

- `PROJECT_STATUS.md`
- `ASSET_BIBLE.md`
- `CHARACTER_BIBLE.md`
- `TECHNICAL_ARCHITECTURE.md`
- `CHANGELOG.md`
- `README_FIRST.md`
- `README.md` marked as legacy prototype notes.

### Next milestone

Open a copy of the Blender source in Blender 4.x, relink textures, inspect topology/rig/weights and deformation, then decide whether it is suitable as a base for a separate medic model. Preserve the original source.


## 2026-12-19 — First medic 3D blockout

- Created `assets/characters/char_german_medic_blockout.glb` as an initial unrigged geometric blockout.
- Added reproducible generator `dev/build_medic_blockout.py`.
- The blockout includes approximate adult proportions, field clothing silhouette, boots, helmet, braid, belt pouches and medical satchel.
- Verified GLB re-import and mesh bounds with trimesh; did not run Godot or Blender.
- Explicitly marked the asset as non-production and non-canonical; source Business Girl blend remains untouched and unvalidated.
- Updated `PROJECT_STATUS.md`, `ASSET_BIBLE.md`, `CHARACTER_BIBLE.md` and `TECHNICAL_ARCHITECTURE.md`.


## 2026-12-21 — Medic candidate integrated into Godot project files

- Added `assets/characters/char_german_medic.glb` from the owner-supplied Claude output; GLB is textured, skinned and contains 12 animation clips.
- Added `CharacterData.visual_asset_id`; the legacy relationship key `reyes` is retained while its visual resolves to `char_german_medic`.
- Added standalone animation review scene `scenes/dev/medic_animation_viewer.tscn` with clip selection, play, pause, restart and loop toggle.
- Added `docs/MEDIC_ASSET_HANDOFF.md`, `docs/ANIMATION_LIST.md`, `docs/RIG_NOTES.md` and `docs/EXPORT_NOTES.md`.
- Removed the superseded unrigged `char_german_medic_blockout.glb` and `dev/build_medic_blockout.py`.
- Updated `PROJECT_STATUS.md`, `AGENT_HANDOFF.md`, `README_FIRST.md`, `CHARACTER_BIBLE.md` and `ASSET_BIBLE.md`.
- Verification boundary: GLB structure/animation data inspected and files integrated; Godot editor import, preview execution, rendered appearance and playback were not run because Godot is unavailable in this environment.
- Candidate remains unapproved; source author/licence and redistribution rights remain unverified.

## 2026-12-21 — Prototype removed and rebuilt; Reyes removed

- Removed the entire legacy prototype (it was based on a different game): all old scripts and scenes, the five legacy character resources including `reyes`, and the old `dev/` scripts, logs and previews.
- Removed `CharacterData.visual_asset_id` and the Reyes-to-medic routing. The medic GLB and review scene were kept; the GLB has no character ID.
- Built a new minimal vertical slice: `Events`, `MetaProfile` (persistent knowledge), `TimeManager`, `GameState`, `LoopManager`, `KnowledgeCatalog`, a first-person player, a test area with one NPC routine, a knowledge-locked door, a journal HUD and a headless smoke test.
- Rewrote `README.md`, `PROJECT_STATUS.md`, `TECHNICAL_ARCHITECTURE.md` and `AGENT_HANDOFF.md`; updated `README_FIRST.md`, `CHARACTER_BIBLE.md`, `ASSET_BIBLE.md` and the medic docs.
- Verification boundary: no Godot was available; nothing has been imported or run.
- Open: `GAME_DESIGN.md` is truncated on disk.

## 2026-12-21 (later)
- Replaced the Anya/shed test content with a placeholder ambush opening: road, wrecked truck, forest edge, `MedicNpc` (medic GLB, working name "Lena Hoffmann", Proposed), and a clock-driven `RoadPatrol` that ends the loop if the player is spotted.
- Added `CharacterVisual` (GLB fit/animation helper), generic code keypad in the HUD, F9 full profile wipe, death resets via `LoopManager.request_reset("death")`.
- Fixed `medic_animation_viewer.gd` (`look_at` before `add_child`); gitignored extracted medic textures.
- Smoke test passes on Godot 4.8.
- Added F1 debug menu (set time, time speed, teleport, learn all knowledge, god mode, reset, wipe); medic helmet scaled to 80% at load time (`CharacterVisual.HELMET_SCALE`); patrol slowed to 1.5 m/s.

## 2026-12-21 (story)
- Added GAME_DESIGN.md section 12A: Proposed story spine for the slice (the ambush was not an accident; a German officer outside the squad sold the route). Owner-chosen direction, not yet approved canon.
- Added the placeholder farmstead (west of the road) with `RouteSatchel`: teaches `route_schedule`, unlocks a new medic line; debug-menu "Farm" teleport; smoke test covers the chain.

## 2026-12-22
- Owner-tested the farmstead on Godot 4.8 (WSL2 project, Windows exe): satchel, journal entry and medic line work.
- Fixed the HUD notice panel clipping long or stacked messages (panel now grows upward).
- Medic dialogue is now data-driven: `scripts/data/dialogue_catalog.gd` holds ordered rules (knows/unknown/flag/no_flag, learns/sets); `MedicNpc.interact` just calls `DialogueCatalog.speak("lena")`. Behaviour unchanged; smoke test passes (21 checks) on Godot 4.8.
- Patrol schedule is now data-driven: `scripts/data/schedule_catalog.gd` (start hour, route, speed, spot ranges, taught knowledge); `RoadPatrol` reads its entry by `schedule_id` and `main.gd` spawns one walker per catalog entry. Behaviour unchanged; smoke test passes (21 checks).

## 2026-12-22 (story idea)
- Recorded the owner's proposed later twist in GAME_DESIGN.md section 12B: two other people are also looping (one neutral and romanceable, one with opposing interests). Proposed only; not approved canon and not for the slice.
- Added the placeholder checkpoint (south end of the road, z=40): barrier, hut and an unnamed Soviet soldier (`SpeakerNpc`, generic capsule NPC driven by `DialogueCatalog`). First talk teaches `checkpoint_soldier` and `checkpoint_brother`; knowing the brother changes her next line (she listens but still refuses passage). Debug-menu "Checkpoint" teleport. Smoke test passes (25 checks). Not yet owner-tested. Follows GAME_DESIGN.md section 7 (example scenario).
- Checkpoint fix: the soldier no longer teaches `checkpoint_brother`. It is learned from a letter on a crate by the hut (`ClueItem`), and she softens only if it was learned in an earlier loop (`MetaProfile.knew_before_loop`, in-memory per-loop tracking; dialogue rule key `known_before_loop`). Smoke test passes (24 checks).
- Added the secret forest passage: `PassageHatch` in the east forest (24, 30). First use teaches `forest_passage`; afterwards it carries the player to (18, 54), beyond the checkpoint. Debug-menu "Passage" teleport. Smoke test passes (26 checks). Not yet owner-tested; nothing exists beyond the exit yet (facility is next).
- Added the placeholder facility beyond the checkpoint (bunker at about (18, 64)): `FacilityDoor` with a 4-digit keypad (code in `FacilityDoor.CODE`, learned from a note on the checkpoint hut as `facility_password`), and signed orders on the desk teaching `officer_involvement` (Lena reacts). Debug-menu "Facility" teleport. Smoke test passes (30 checks). Not yet owner-tested. Code 4417 and all text are placeholders.
