# DEAD RECKONING — ASSET BIBLE

**Version:** 2.0  
**Status:** Visual direction established; textured and rigged medic candidate integrated; owner review and source licence verification pending  
**Engine:** Godot — exact version to be verified

This document defines the visual identity, asset requirements and production workflow for Dead Reckoning.

---

## 1. Visual identity

The game should have a realistic, cinematic and historically grounded visual style.

The setting is a fictional rural Soviet region in 1943.

The visual direction should prioritize:

1. Believable human faces and anatomy.
2. Historically inspired clothing and equipment.
3. Convincing rural architecture and interiors.
4. Natural materials, weathering and environmental wear.
5. Cohesive lighting, atmosphere and color grading.
6. Clear gameplay readability.

Avoid exaggerated anime proportions, generic videogame character designs and unrelated visual styles mixed together.

## 2. Character art direction

Major characters must be individually recognizable.

Requirements:

- Natural human proportions.
- Believable faces and skin.
- Realistic hair.
- Period-appropriate clothing and equipment.
- Distinct silhouettes.
- Consistent appearance between references and final models.
- Appropriate wear and condition for the character's circumstances.

The protagonist should look like an ordinary soldier rather than a heroic action figure.

The four female German squadmates must each have distinct identities and appearances. Their designs must remain grounded in the established visual style.

Soviet soldiers and civilians must receive the same quality of character design and visual care.

## 3. Character reference requirements

For each major character, produce:

- Full-body front view.
- Full-body side view.
- Full-body back view.
- Face close-up.
- Clothing and equipment breakdown.
- Hair reference.
- Expression sheet.
- Color and material notes.
- Body proportions and silhouette.

Reference images are visual specifications. They are not automatically production-ready models.

## 4. Asset production philosophy

The project should establish and approve its visual foundation before large-scale gameplay content production.

Recommended sequence:

1. Establish the visual style.
2. Design and approve the protagonist.
3. Design and approve the four squadmates.
4. Develop important recurring characters.
5. Establish a consistent character model pipeline.
6. Build the environment asset library.
7. Build the equipment and prop library.
8. Test assets in Godot.
9. Expand implementation using approved assets.

Existing code and gameplay systems should still be audited and preserved where useful.

## 5. Asset categories

### Characters
- Protagonist.
- Four German squadmates.
- Soviet soldiers.
- Civilians and villagers.
- Other German military personnel.
- Special story characters.
- Background NPCs.

### Environments
- Rural houses.
- Farm buildings.
- Village structures.
- Forests and vegetation.
- Roads and terrain.
- Military checkpoints.
- Military facilities.
- Underground spaces.
- Interiors and furniture.

### Gameplay props
- Weapons and ammunition.
- Military equipment.
- Medical supplies.
- Radios and communication equipment.
- Documents and clues.
- Keys and locks.
- Interactable machinery.
- Supplies and containers.

### Presentation
- UI graphics.
- Journal and map elements.
- Decals and signage.
- Particles and effects.
- Ambient audio.
- Foley and weapon audio.
- Music and cinematic assets.

## 6. Character production pipeline

For each named character:

1. Approve the character brief in `CHARACTER_BIBLE.md`.
2. Generate visual concepts.
3. Select and approve the visual direction.
4. Produce a complete reference sheet.
5. Create or source the 3D model.
6. Check anatomy, topology and deformation.
7. Establish the rig.
8. Create or retarget animations.
9. Prepare materials and textures.
10. Export in a suitable format.
11. Import into Godot.
12. Test at gameplay distance and under gameplay lighting.
13. Record source, licensing and modifications.

Do not treat a generated image as a finished 3D character.

## 6A. German medic production candidate (2026-12-21)

- Main asset: `assets/characters/char_german_medic.glb` (textured, skinned GLB with 12 animation clips).
- Working source: owner-supplied `char_german_medic_working.blend`; preserve it separately from the project export.
- Source base: owner-supplied Business Girl character. Original face/body and source rig were retained; the derivative includes a new field uniform, boots, helmet, satchel, braid and material work.
- Export budget reported in the asset handoff: approximately 86,426 triangles, 23 meshes, 134 exported joints, 28 materials and 48.5 MB. Actual uploaded GLB is approximately 46 MB on disk; report file size from the actual delivered copy when needed.
- Textures are embedded in the GLB. The imported GLB is used by the existing `SquadMember` visual loader through `CharacterData.visual_asset_id`.
- Animation review scene: `scenes/dev/medic_animation_viewer.tscn` (open in editor and press F6).
- Status: candidate, not approved. Source author/licence, historical accuracy, in-engine appearance, performance and LODs remain unverified. Do not ship or redistribute until source terms are confirmed.
- The earlier unrigged blockout and its generator have been removed from the active project because this candidate supersedes them.

## 7. Environment production

Use handcrafted scenes for major locations and modular kits for repeatable construction.

### Handcrafted locations
- Main village layout.
- Farmstead.
- Military checkpoint.
- Facility.
- Story-critical interiors.
- Secret passages and landmarks.

### Modular assets
- Walls.
- Doors and windows.
- Roofs.
- Fences and gates.
- Furniture.
- Barriers and sandbags.
- Crates and storage.
- Vegetation.
- Rocks and debris.

Procedural placement may be used for minor environmental dressing. It must not move critical story objects or change required routes unpredictably.

## 8. Godot import standards

- Prefer GLB/glTF for interchange where suitable.
- Confirm the actual Godot version.
- Use consistent scale and orientation.
- Apply transforms appropriately before export.
- Use clear object origins and pivots.
- Separate render and collision meshes where useful.
- Reuse materials where appropriate.
- Configure texture compression intentionally.
- Use LODs where necessary.
- Test materials and animation compatibility in Godot.
- Profile assets in their intended gameplay environment.

Do not assume an asset will render identically in every engine or renderer. Validate it in the actual project.

## 9. Naming conventions

Use lowercase snake_case for filenames and stable IDs.

Examples:

- `char_protagonist.glb`
- `char_german_medic.glb`
- `env_village_house_01.glb`
- `prop_wooden_crate_01.glb`
- `weapon_rifle_01.glb`
- `mat_weathered_wood.tres`
- `tex_village_wall_albedo.png`

Stable character and gameplay IDs must not depend on filenames.

Renaming a file must not silently change a character's identity.

## 10. Asset manifest

Maintain a manifest for external and generated assets.

Suggested fields:

- Asset ID.
- Display name.
- Category.
- File path.
- Source URL or vendor.
- Creator.
- License.
- Attribution requirements.
- Commercial-use permission.
- Modification permission.
- Redistribution restrictions.
- Date acquired.
- Modifications made.
- Godot import status.
- Performance notes.

Never assume an asset is free for commercial use simply because it can be downloaded without payment.

## 11. AI-generated assets

AI tools may be used for:

- Character concept art.
- Visual reference sheets.
- Environment concepts.
- Prop concepts.
- Texture concepts.
- Mood boards.
- Suitable 3D asset generation.

Before integrating any generated asset:

- Check the tool's usage and commercial terms.
- Check output licensing and ownership terms.
- Inspect topology, UVs, materials and scale where relevant.
- Retopologize or simplify where necessary.
- Create appropriate collision and LODs.
- Confirm consistency with the approved visual direction.

Generated concepts are not automatically final assets.

## 12. Legacy assets and discarded attempts

Previous Blender character attempts were judged unsatisfactory and are not approved designs.

Treat those attempts as discarded. Do not use them as the visual foundation for new characters.

Existing project assets may still be inspected for technical usefulness, but they must pass the current visual and technical acceptance standards.

Old character preview renders and legacy character names are not automatically approved content.

## 13. User-supplied character source candidate — Business Girl

**Status: Candidate for evaluation only; not approved as a final character or Godot asset.**

The owner supplied two archives on 2026-12-18:

- `Business+girl_Blend.zip`: contains `business girl Final.blend` (approximately 244 MB).
- `Business+girl_Texture.zip`: contains 277 image files (184 JPG, 85 PNG, 8 TGA; approximately 228 MB uncompressed).

Static inspection of the blend file found Character Creator-style object/material naming, including `CC_Base_Body`, `CC_Base_Eye`, `CC_Base_EyeOcclusion`, `CC_Base_Teeth`, `CC_Base_Tongue` and `Business girl_rig`. Texture inventory includes head/body diffuse and normal maps, eye maps, hair transparency/opacity maps and clothing maps. The blend references absolute Windows paths that are not present in the current inspection environment; the supplied texture archive has a separate directory layout.

A combined handoff archive, `Business_Girl_Source_Bundle.zip`, preserves both supplied folder structures and includes `SOURCE_ASSET_HANDOFF.md`. This is a convenience package, not a relinked or converted asset.

**Not yet verified:** visual appearance in Blender, mesh topology, UV quality, skin weights, facial rig, expression controls, animation deformation, material path recovery or Godot import. Blender was not available in the inspection environment. Do not claim that the model is production-ready. Open a copy in Blender 4.x, use Find Missing Files against the extracted texture folder, inspect the character and rig, and save a separate working copy. Preserve the original `.blend`.

The business outfit and accessories are not suitable for the 1943 setting and must be replaced or redesigned. If the base mesh passes evaluation, create a separate medic derivative with period-appropriate clothing, hair, boots, helmet and medical equipment. Confirm the source license and attribution/modification terms before use.

## 14. Asset acceptance checklist

An asset is ready for integration when:

- Its source and license are recorded.
- It matches the approved visual direction.
- Scale and orientation are correct.
- Materials render correctly in Godot.
- Collision is suitable.
- Performance is acceptable.
- Naming and folder placement follow conventions.
- It has been tested in the intended scene.
- It is marked as final, prototype or placeholder.

## 15. Production status

No character or environment concept should be considered approved merely because it has been generated or discussed.

Approval must be explicitly recorded in the project documentation.

The current production priorities are:

1. Establish the visual style.
2. Develop the protagonist.
3. Develop the four German squadmates.
4. Approve the main character reference pipeline.
5. Establish the first environment and equipment assets.