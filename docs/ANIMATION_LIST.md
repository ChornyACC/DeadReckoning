# German Medic — Animation List

**Asset:** `res://assets/characters/char_german_medic.glb`  
**Status:** Candidate clips present in the GLB; visual/gameplay approval pending.  
**Source handoff:** `docs/MEDIC_ASSET_HANDOFF.md`

All clips were authored at 24 fps. The loop suffix is part of the exported glTF clip name; the review scene exposes a Loop checkbox so each clip can be auditioned as a loop or one-shot.

| Clip | Duration | Intended use | Loop intent |
|---|---:|---|---|
| `Idle_Breathing_loop` | 4.00 s | Standing idle | Loop |
| `Walk_loop` | 1.00 s | Walking locomotion (in-place) | Loop |
| `Run_loop` | 0.67 s | Running locomotion (in-place) | Loop |
| `Crouch_Idle_loop` | 4.00 s | Crouched idle | Loop |
| `Crouch_Walk_loop` | 1.33 s | Crouched locomotion | Loop |
| `Hit_Standing` | 1.25 s | Frontal hit reaction | One-shot |
| `Hit_Running` | 1.50 s | Run, stumble and brace reaction | One-shot |
| `Death` | 2.67 s | Fall onto back | One-shot |
| `Kneel_Treat_loop` | 4.00 s | Kneeling treatment; assumes patient low and about 0.5 m ahead | Loop |
| `Revive_Soldier_loop` | 2.00 s | Chest-compression rhythm | Loop |
| `Medical_Interact_Stand_loop` | 3.00 s | Standing medical interaction | Loop |
| `Hold_Medical_Bag_loop` | 3.00 s | Hand resting on slung satchel | Loop |

## Review notes

- Locomotion clips are in-place; the game controller must supply character translation.
- The treatment/revive clips assume a correctly positioned patient. No patient alignment/interaction system is included in this asset import.
- `Hold_Medical_Bag_loop` animates the hand resting on the attached satchel; the bag is not detached or independently carried.
- These are procedural keyframed animations, not motion capture, and require owner review before gameplay use.
