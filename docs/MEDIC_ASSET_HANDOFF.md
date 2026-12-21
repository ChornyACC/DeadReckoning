# char_german_medic — asset handoff

**Status: CANDIDATE (not approved, not final canon).**

> **Package availability note (2026-12-21):** This project package includes the exported GLB and this handoff document. The separately described working `.blend` was supplied to the owner as `char_german_medic_working.blend`; the reproducible `dev/medic_pipeline/scripts/` directory and texture inspection folder were not present in the files supplied for this integration package. The GLB embeds its textures. Do not assume those omitted pipeline scripts are included here.

Produced 2026-12-19 from the owner-supplied Business Girl Blender source. Identity, name and final uniform specification remain OPEN per `CHARACTER_BIBLE.md`. The earlier unrigged blockout was a separate superseded asset and has since been removed from the active project.

## Files
| File | Purpose |
|---|---|
| `assets/characters/char_german_medic.glb` | Godot-ready skinned model + 12 animations, textures embedded (48.5 MB) |
| `dev/medic_pipeline/char_german_medic_working.blend` | Working Blender 5.0 file, all textures packed, 12 actions, ARP-style control rig intact (47.8 MB) |
| `dev/medic_pipeline/scripts/` | Reproducible build scripts `01`–`08` + helpers (run in order; see "Rebuild") |
| `dev/medic_pipeline/textures/` | Texture files used (JPG/PNG) for inspection; the GLB already embeds them |
| `dev/previews/medic/` | Hero renders (Cycles) and animation contact sheet |

The original source `.blend` and textures were never modified (read-only backup made first).

## Source model inspection findings (Blender 5.0.1, headless)
- Main set found as expected: `CC_Base_Body` (13,460 verts, 55 face shape keys), `CC_Base_Eye`, `CC_Base_EyeOcclusion`, `CC_Base_Teeth`, `CC_Base_Tongue`, `Eyelash`, `Female_Angled` (eyebrows), `Twist_Half_Up` (hair), rig `Business girl_rig`.
- **Texture links were not broken in practice:** all 110 images were already *packed inside* the `.blend` (the Windows paths are irrelevant). Nothing needed relinking.
- The file also held an unused duplicate import set (`RootNode` + `*.001` meshes), a Mask modifier hiding body areas under the old suit, Faceit control rigs, and ~10 leftover CC/Faceit actions. These were removed from the working/export file (kept in the original backup; Faceit objects kept in a hidden archive collection).
- Rig: Auto-Rig Pro-style, 529 bones, 133 deform bones, IK/FK controls. **Reused**; one bone added: `prop_satchel` (deform, child of `root.x`).
- Character height in source: 1.79 m (the game rescales — see Integration).
- **License / author / provenance: NOT FOUND in the blend or archives. Unverified.** Do not ship until confirmed.

## What was built
- Kept the original face, body and rig. Removed business clothing/jewellery/long hair.
- Garments derived from the body surface (inherit its skin weights): tunic (collar, placket, buttons, 4 pocket flaps), trousers, belt, boots (derived shaft + lofted shoe), Red Cross armband.
- Modelled: Stahlhelm-profile helmet, medical satchel (canvas/leather/metal slots) with cross-body strap, three-strand braid, Red Cross decals (helmet L/R, satchel flap).
- **Insignia decision (PROPOSED, needs owner approval):** Red Cross only. No Nazi/political symbols.

## Rig notes for animators
- GLB skeleton = deform bones only (134 joints). Bone names are ARP deform names (`root.x`, `spine_01.x`, `head.x`, `hand.l`, `thigh_stretch.l`, finger/face bones, …) + `prop_satchel`.
- In the `.blend`, animate the control bones (`c_root_master.x`, `c_spine_0x.x`, `c_head.x`, `c_foot_ik.l/r`, `c_hand_ik.l/r`, pole targets `c_leg_pole.*`, `c_arms_pole.*`). IK arms/legs are on by default (`ik_fk_switch`=0).
- Rest/bind pose is a T-pose.

## Animations (24 fps, authored procedurally from IK foot/hand/pelvis/spine targets; not mocap)
| Clip | Frames | Length | Loop | Notes |
|---|---|---|---|---|
| Idle_Breathing | 96 | 4.0 s | yes | |
| Walk | 24 | 1.0 s | yes | in place |
| Run | 16 | 0.67 s | yes | in place |
| Crouch_Idle | 96 | 4.0 s | yes | |
| Crouch_Walk | 32 | 1.33 s | yes | |
| Hit_Standing | 30 | 1.25 s | no | frontal hit |
| Hit_Running | 36 | 1.5 s | no | run → stumble → braced stand |
| Death | 64 | 2.67 s | no | knees buckle, falls onto back |
| Kneel_Treat | 96 | 4.0 s | yes | assumes patient ~0.5 m in front, low |
| Revive_Soldier | 48 | 2.0 s | yes | chest-compression rhythm |
| Medical_Interact_Stand | 72 | 3.0 s | yes | hands at waist-front |
| Hold_Medical_Bag | 72 | 3.0 s | yes | hand rests on slung satchel (bag is not detached) |

Loop clips are exported with a `_loop` suffix; Godot 4.7.2 strips it and sets loop mode (verified). Loop seams measured in Godot: ≤0.04° rotation, 0 mm position. Measured ground contact: all clips within 3 mm of floor.

## Materials / textures (28 PBR materials, Godot-ready)
- **Derived from supplied maps:** skin (head/body/arm/leg diffuse+normal+AO/roughness; freckles added procedurally to the head diffuse), nails, teeth, tongue. Eyes: iris repainted hazel-green, sclera redness reduced. Hair/brows/lashes/scalp: recoloured chestnut from the supplied opacity/diffuse atlases.
- **Generated procedurally in this pipeline (not from the supplied pack):** wool twill (feldgrau), black/brown leather, canvas, metal, helmet paint, braid, Red Cross art.
- Packing: Base colour / normal / ORM (R=AO, G=roughness, B=metallic). Opaque maps embedded as JPEG (q92, normals q95); alpha maps as PNG. Max 2048². Hair, brows, lashes, scalp, decals = alpha-scissor; cornea/eye-occlusion = alpha.
- No subsurface scattering in glTF — set in Godot if desired.

## Budget
86,426 triangles, 23 meshes, 134 joints, 48.5 MB GLB. Largest: body 26.9k, hair 18.5k (heavy), tunic 11.9k, trousers 7.2k. Not LOD'd or profiled in-game.

## Verified (by me, Godot 4.7.2 headless, in a copy of the supplied project)
- GLB imports with no errors; 134 bones, 23 meshes, 28 materials with albedo/normal/AO, 12 animations.
- Through the project's real `SquadMember` code path (with a temporary `CharacterData.id = "char_german_medic"`): visual is normalised to exactly 1.72 m, feet at y=0, faces game-forward (-Z) after the script's 180° yaw, and `AnimationPlayer` clips drive the bones.

## NOT verified
- How it *looks* in Godot's renderer (headless has no renderer). All previews are Blender renders.
- Face/identity approval; historical uniform accuracy (not validated by a specialist).
- In-game performance/LOD; shadows; hair sorting under gameplay lighting.
- Cloth is not simulated; deformation was checked visually in crouch/kneel/run poses only.
- Facial shape keys are in the `.blend` (55) but **not exported** to the GLB.

## Known weaknesses
- Boots are simple (no laces/detailed sole). Tunic/trousers follow the body closely (bust/hip visible), no real folds. Braid is a rigid rope-style mesh without physics. Medical-interaction clips assume a patient position that doesn't exist yet. Animation is clean but not hand-polished.

## Integration notes
- `SquadMember` loads `res://assets/characters/<CharacterData.id>.glb`. The legacy medic resource is `reyes` (display "Medic Reyes", legacy/not canon). The proposed `Lena Hoffmann` is not approved. **A stable ID decision is needed** before wiring (see open questions). Nothing in the game currently plays animations; `AnimationPlayer` is inside the GLB scene.

## Rebuild
Scripts expect: Blender 5.0.1 (`bpy` wheel, Python 3.11), Pillow, SciPy, NumPy; paths are hard-coded to the original work folder (edit `/home/claude/...`). Order: `01_build_working` → `02_clothes` → `03_boots` → `04_equipment` → `04b_collar` → `04c_details` → `05_textures` → `06_materials` → `07_animations` → `08_export` → `patch_glb.py`.
