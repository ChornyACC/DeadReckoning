# DEAD RECKONING — NEW AGENT HANDOFF

**Prepared:** 2026-12-18  
**Purpose:** Give a fresh development agent enough verified context to continue without relying on the previous conversation.

## Read first

1. `README_FIRST.md`
2. `GAME_DESIGN.md`
3. `CHARACTER_BIBLE.md`
4. `ASSET_BIBLE.md`
5. `TECHNICAL_ARCHITECTURE.md`
6. `PROJECT_STATUS.md`
7. `CHANGELOG.md`

`README.md` is legacy prototype documentation, explicitly marked as such. Do not treat its old character names, relationship mechanics or asset advice as current canon.

## Project identity and creative direction

- Game title: **Dead Reckoning**. Project directory remains `WarLoop`.
- Engine: Godot 4.7.2 stable was observed in the owner's console (`4.7.2.stable.official.ed1daf0bf`).
- Genre: realistic, cinematic, historically inspired first-person narrative game with a repeating-day mystery.
- Setting: fictional rural Soviet region, Eastern Front, 1943.
- Protagonist: ordinary adult male German soldier; he alone normally remembers previous loops.
- Main squad: four adult female German soldiers. This is an intentional creative premise.
- Relationships may develop with squadmates, Soviet characters and civilians. Romance is optional and character-specific.
- Do not silently change approved design decisions. Mark ideas Proposed/Open until explicitly approved.

## Technical baseline

- The latest supplied code snapshot inspected was `WarLoop(2).zip`.
- It contains one main scene, 17 GDScript files, six gameplay/system autoloads plus the SmokeTest autoload, five legacy CharacterData resources, and a code-built greybox environment.
- Prototype systems include FPS movement/combat, enemies, squad behavior, looting, civilians, camp, day clock, relationships, loop reset and basic meta persistence.
- This agent did not run Godot. The owner reported a passing headless smoke test on their machine. Do not represent that as an independently reproduced result.
- SmokeTest is designed to quit automatically with exit code 0 on success and 1 on failure.
- **Important:** SmokeTest mutates `user://meta_profile.json` (including looting XP and `knows_farm_patrol`). Back up/restore the profile before repeated test runs.
- Do not begin a large rewrite until the current project has been run and relevant systems have been checked.

## Current character asset task

The owner supplied two separate archives:

- `Business+girl_Blend.zip`: contains `business girl Final.blend`, approximately 244 MB.
- `Business+girl_Texture.zip`: contains 277 image files (184 JPG, 85 PNG, 8 TGA; approximately 228 MB uncompressed).

Static inspection found Character Creator-style identifiers (`CC_Base_Body`, eye/eye-occlusion, teeth, tongue) and a `Business girl_rig` name. The blend references original absolute Windows paths on a different drive. The texture archive contains useful-looking skin, eye, hair and clothing maps but does not recreate those original absolute paths.

A preservation package `Business_Girl_Source_Bundle.zip` was prepared. It keeps both original folder trees and contains `SOURCE_ASSET_HANDOFF.md` with the inspection notes and next steps.

**Do not overstate validation:** Blender was unavailable to this agent. The model has not been visually inspected, texture links have not been repaired, topology/UVs/weights/facial rig/deformation have not been tested, and no GLB has been exported or imported into Godot. It is a candidate source mesh only, not an approved character asset and not confirmed to be the previously discussed Riya model. Preserve the source blend and work on a copy. Check its license.

## Medic visual brief

The first squad character being explored is the medic. Approved-for-exploration visual direction:

- Adult woman; realistic, naturally feminine and attractive but believable.
- Delicate but softly angular face; hazel-green eyes; freckles.
- Chestnut-brown long hair in a practical thick braid with a few loose strands.
- Warm approachable expression; fit, healthy physique.
- Worn grey-green 1943 field clothing, practical boots, field helmet and medical satchel.
- No modern glamour styling. Replace the business outfit/accessories if the source mesh is used.

Her name, final identity, final uniform details and canon are still open. See `CHARACTER_BIBLE.md`.

## Immediate next actions

1. Open a copy of `business girl Final.blend` in Blender 4.x.
2. Use **File → External Data → Find Missing Files** and point to the extracted `Texture_Source` folder from the source bundle; manually inspect any unresolved maps.
3. Inspect the face, body, hair, topology, UVs, armature, weights, facial controls and basic pose deformation.
4. Confirm the source license and attribution/modification permissions.
5. Decide whether the base mesh is suitable. If yes, create a separate medic derivative; do not overwrite the source.
6. Replace modern clothing/accessories with historically grounded 1943 clothing and medical equipment.
7. Export a small GLB test and validate scale, materials, rig and animation in the actual Godot project.
8. Update `PROJECT_STATUS.md`, `ASSET_BIBLE.md`, `CHARACTER_BIBLE.md` and `CHANGELOG.md` with results.

## Latest asset progress (2026-12-21)

A textured, skinned German medic candidate derived from the owner-supplied Business Girl Blender source is now integrated at `assets/characters/char_german_medic.glb`. It contains embedded textures and 12 clips. The old unrigged blockout and its generator were removed as superseded. The working Blender file is preserved separately by the owner; do not overwrite the original/source backup.

The game keeps the existing narrative/relationship ID `reyes` for compatibility, while `resources/characters/reyes.tres` sets `visual_asset_id = "char_german_medic"`. `SquadMember` resolves this optional visual ID when loading the GLB. A standalone review scene is available at `scenes/dev/medic_animation_viewer.tscn` (open in Godot and press F6). Animation, rig and export details are in `docs/ANIMATION_LIST.md`, `docs/RIG_NOTES.md`, `docs/EXPORT_NOTES.md` and `docs/MEDIC_ASSET_HANDOFF.md`.

The GLB structure and animation channels were inspected directly. The current environment does not have Godot installed, so editor import, visual rendering and interactive animation playback remain unverified. The model remains a candidate, not approved canon. Source author/licence and redistribution terms are unverified; do not ship until confirmed. See `PROJECT_STATUS.md` for the current priorities and verification boundary.

## Documentation rules

- `GAME_DESIGN.md`: game vision and gameplay decisions.
- `CHARACTER_BIBLE.md`: character canon and proposals.
- `ASSET_BIBLE.md`: visual direction, asset requirements and asset pipeline.
- `TECHNICAL_ARCHITECTURE.md`: current and target system architecture.
- `PROJECT_STATUS.md`: factual progress, risks, tests and next actions.
- `CHANGELOG.md`: dated decisions and milestones.
- Update status and changelog at the end of each work session.
- Separate owner-reported results, direct inspection findings, assumptions and unverified items.
