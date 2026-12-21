# German Medic — Export and Godot Integration Notes

## Asset

- GLB: `assets/characters/char_german_medic.glb`
- Blender working file supplied by owner: `char_german_medic_working.blend` (keep an untouched backup outside the project before editing).
- The GLB contains embedded textures, skinned meshes, a deform skeleton and 12 animation clips.

## Runtime integration

The legacy prototype code (including the `SquadMember` loader and the `reyes` character) was removed on 2026-12-21. The GLB is currently only used by `scenes/dev/medic_animation_viewer.tscn`; no gameplay code references it.

The existing squad loader applies the project's current 1.72 m visual-height normalization and a 180-degree yaw offset. The standalone review scene applies the same normalization/orientation for consistency.

## Animation review

Open `scenes/dev/medic_animation_viewer.tscn` in Godot 4.7.2 and press F6. Use the dropdown to select a clip, then Play, Pause or Restart. The Loop checkbox changes the selected imported animation's loop mode for review. Number keys 1–9 select the first nine clips. Esc closes the running preview.

## Import checklist for the owner/editor

1. Open the project in Godot 4.7.2 and allow the GLB import to complete.
2. Open the animation viewer and inspect front/side/back appearance, material rendering and every clip.
3. Check hair/alpha sorting, shadows, normal maps and skin appearance under gameplay lighting.
4. Check locomotion transitions and floor contact in motion; review the treatment/revive patient alignment separately.
5. Profile the 86k-triangle candidate and consider hair simplification/LODs if needed.
6. Confirm the original source model's creator, licence, modification and redistribution terms before shipping.

## Verification boundary

The GLB binary structure, embedded image payloads, skeleton and animation channels were inspected outside Godot. This package has not been opened or run in the Godot editor in the current environment. Therefore editor import success, rendered appearance, playback quality and performance are explicitly pending owner-side visual verification. Do not treat the viewer scene's presence as proof of a successful runtime test.
