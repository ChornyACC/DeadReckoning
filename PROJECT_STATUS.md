# DEAD RECKONING — PROJECT STATUS

**Version:** 2.0  
**Last updated:** 2026-12-21  
**Current phase:** German medic production candidate imported into project files; owner-side Godot visual and animation review pending

---

## 1. Current game direction

Dead Reckoning is a realistic, cinematic, historically inspired first-person game set on the Eastern Front in 1943.

The protagonist is an ordinary adult male German soldier who alone remembers previous loops under normal circumstances.

His main squad consists of four adult female German soldiers.

Relationships can develop with German squadmates, Soviet characters and civilians.

The world resets between loops. The protagonist retains knowledge.

The approved direction is defined in `GAME_DESIGN.md`.

## 2. Project snapshot audited

The initial audit was performed against `WarLoop.zip`. The latest source snapshot inspected for this handoff is `WarLoop(2).zip`, uploaded on 2026-12-18. The two character source archives were also inspected separately.

The archive contains a Godot project with:
- `project.godot`
- One main scene.
- 17 GDScript source files.
- Six gameplay/system autoloads plus the development smoke-test autoload.
- Five CharacterData resources.
- A code-built environment.
- Development scripts, logs and preview images.

The archive is a snapshot. It does not automatically reflect subsequent changes made locally by the project owner.

## 3. Engine version

`project.godot` declares Godot feature version `4.7`.

The legacy `README.md` specifies Godot 4.7.2 stable.

The owner reported running the project with `Godot Engine v4.7.2.stable.official.ed1daf0bf` on 2026-12-18.

## 4. Existing implemented structure

### Autoloads
- Events.
- MetaProfile.
- TimeManager.
- GameState.
- Relationships.
- LoopManager.
- SmokeTest.

### Gameplay scripts
- Player.
- Enemy.
- SquadMember.
- CharacterData.
- GameHUD.
- LevelBuilder.
- Civilian.
- CampSite.
- LootCrate.

### Scene structure
- One main scene.
- Most world and actor construction is performed by scripts.

## 5. Existing prototype functionality

The source code contains implementations for:

- First-person movement.
- Shooting and reloading.
- Enemy patrol and combat behavior.
- Squad following and orders.
- Player supplies and loot.
- Civilian interaction.
- Camp establishment.
- A continuous day clock.
- Temporary relationship state.
- Persistent meta flags and skill XP.
- Death and day-end loop resets.
- A development cheat console.
- A headless smoke-test script.

These are features found in the source code. Their runtime reliability has not yet been verified.

## 6. Existing environment

The supplied snapshot describes a roughly 200 × 200 metre code-built blockout.

It includes:
- Ambush wreckage.
- Farmhouse and barn.
- Forest.
- Patrol routes.
- Five loot crates.
- One civilian.
- A camp site.
- Six enemies.
- Four squad members.

It is not yet the intended final village/checkpoint/facility environment.

## 7. Existing characters

Legacy resources:
- Harlan.
- Elias.
- Reyes.
- Vance.
- Marta.

The four squad resources are spawned as squad members. Marta is a civilian.

These resources are legacy prototype content, not approved final character designs.

The protagonist currently has no dedicated CharacterData resource in the supplied snapshot.

The new squad proposals Greta Müller, Lena Hoffmann, Elise Keller and Franziska Weber remain proposals.

## 8. Asset status

The active project now contains `assets/characters/char_german_medic.glb`, a textured, skinned candidate derived from the owner-supplied Business Girl Blender source. It contains embedded textures, 23 meshes, 28 materials, 134 exported joints and 12 animation clips (see `docs/MEDIC_ASSET_HANDOFF.md`).

The old unrigged `char_german_medic_blockout.glb` and its generator have been removed because the production candidate supersedes them. The original source Blender file must remain preserved separately and must not be overwritten.

The candidate is not approved canon. The source author/licence and redistribution terms are unverified. Rendered appearance in Godot, historical accuracy, in-game performance and LODs remain unverified. The current uploaded GLB is about 46 MB.

The existing `SquadMember` loader now supports `CharacterData.visual_asset_id`. The existing internal relationship ID `reyes` is preserved for compatibility; `resources/characters/reyes.tres` points to the new `char_german_medic` visual asset. This does not approve the display name or character identity.

A standalone review scene exists at `scenes/dev/medic_animation_viewer.tscn`. Open it in Godot 4.7.2 and press F6 to inspect the model and audition the 12 clips. See `docs/ANIMATION_LIST.md`, `docs/RIG_NOTES.md` and `docs/EXPORT_NOTES.md`.

**Current verification boundary:** the GLB structure and animation data were inspected directly, and the project files were updated. Godot is not installed in this work environment, so no fresh editor import, scene execution, rendered appearance check or interactive playback test has been performed here.

## 9. Knowledge and persistence status

The current MetaProfile stores:
- Skill XP.
- Persistent meta flags.

The current system is a prototype foundation, not the finished knowledge system.

The new design requires structured discoveries, character dossiers, passwords, routes, event knowledge and journal integration.

Temporary relationship flags and attitudes reset through RelationshipManager.

## 10. Testing status

A headless smoke-test script exists at:

`scripts/dev/smoke_test.gd`

It is registered as an autoload and is designed to run in headless mode.

**Audit result:** Test file found and inspected.  
**Runtime result:** The owner reported a successful `PASS` from the headless smoke test on 2026-12-18. The observed engine banner identified Godot 4.7.2 stable.  
**Passing status:** Reported passing by owner; this agent did not independently rerun the test in this environment.  
**Process behavior:** The test is designed to call `get_tree().quit(0)` on success and exit with code 1 on failure. If the process remains alive in a future run, capture the complete console output and process state before changing the test.

The owner-reported smoke-test pass does not establish that all gameplay systems are fully verified.

## 11. Character source asset evaluation

Two user-supplied archives were inspected on 2026-12-18:

- `Business+girl_Blend.zip` contains `Business girl_Blend/business girl Final.blend` (about 244 MB). Binary strings indicate Blender 4.0-era data, a Character Creator-style character structure (`CC_Base_Body`, eyes, teeth, tongue and eye occlusion), and a `Business girl_rig` name.
- `Business+girl_Texture.zip` contains 277 image files (184 JPG, 85 PNG, 8 TGA; about 228 MB uncompressed), including head/body skin diffuse and normal maps, eye maps, hair transparency/opacity maps and clothing maps.
- The `.blend` references original absolute Windows paths on a different drive. The texture archive preserves a separate folder hierarchy and does not recreate those absolute paths.
- A combined source handoff archive was prepared as `Business_Girl_Source_Bundle.zip`, preserving the original blend and texture folder layouts and adding `SOURCE_ASSET_HANDOFF.md`.

**Assessment:** Promising candidate source mesh for evaluation, not approved for production and not yet confirmed as the previously discussed Riya model. Blender is unavailable in this inspection environment, so visual quality, topology, skin weights, rig deformation, facial controls and repaired material links remain unverified. Do not overwrite the source blend. Next step is to open a copy in Blender 4.x, relink textures, inspect the rig and test deformation. The modern business outfit/accessories will need replacement for the 1943 medic concept. Check the source license before integration.

## 12. Known uncertainties

- Full project import/run behavior beyond the reported smoke-test pass.
- Whether all gameplay systems behave correctly in interactive play.
- Whether any current runtime errors exist.
- Whether legacy character resources are still referenced by all systems.
- Whether the current input and gameplay behavior work as documented.
- Whether the owner has changed source files since the supplied ZIP snapshot.

## 13. Current priorities

1. Open `WarLoop` in Godot 4.7.2, allow the new GLB to import, and run `scenes/dev/medic_animation_viewer.tscn` with F6.
2. Review the face, silhouette, uniform, hair, equipment, material rendering and all 12 animation clips; record approve/revise/reject feedback without silently establishing character canon.
3. Confirm the Business Girl source model's creator and licence, including modification and redistribution/commercial-use terms, before shipping.
4. Test the candidate through the existing `SquadMember` loader in the game and check the 1.72 m normalization, facing, shadows and gameplay lighting.
5. Profile the 86k-triangle model; consider LODs and hair optimization if required.
6. Decide the stable character identity/name and whether the legacy narrative ID `reyes` should eventually be migrated. It is intentionally retained for compatibility in this integration.
7. Design patient alignment and gameplay animation playback for treatment/revive interactions; the clips currently assume a patient placement and are not wired into an interaction system.
8. Continue the technical audit and define the knowledge persistence contract before major gameplay rewrites.

## 14. Handover instructions

A new agent must read all documentation before making changes.

The immediate production task is source-model evaluation in Blender. The owner has reported a passing smoke test; do not rerun it against the active save without backing up/restoring `user://meta_profile.json`, because the test mutates profile progression (including looting XP and a persistent farm-patrol knowledge flag).

Do not perform a full rewrite before the project has been run and its behavior verified.

At the end of each work session, update this document and the changelog.