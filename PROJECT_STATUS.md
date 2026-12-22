# DEAD RECKONING — PROJECT STATUS

**Last updated:** 2026-12-22
**Phase:** Knowledge-first vertical slice, now the ambush opening with the medic.

## Verification boundary

- Verified on the owner's company PC with Godot 4.8 (project declares 4.7; no breaking changes seen): headless smoke test passes and the game launches cleanly with `--rendering-method gl_compatibility` (AMD iGPU).
- Not yet tested on the high-end PC (performance, rendering of the medic GLB at scale).

## What exists

Engine: Godot 4.7 (`project.godot` feature `4.7`). Run `scenes/main.tscn` (F5).

| Area | Files | Notes |
|---|---|---|
| Autoloads | `scripts/autoload/` | `Events`, `MetaProfile`, `TimeManager`, `GameState`, `LoopManager`, plus `SmokeTest` |
| Knowledge IDs | `scripts/data/knowledge_catalog.gd` | `MetaProfile.learn()` rejects IDs not listed here |
| Schedules | `scripts/data/schedule_catalog.gd` | Clock-driven walkers (start hour, route, speed, ranges, taught knowledge); one `RoadPatrol` spawned per entry |
| Dialogue | `scripts/data/dialogue_catalog.gd` | Ordered per-speaker rules (first match wins); new class needs one `--import` run before headless tests |
| Player | `scripts/player/player.gd` | WASD, sprint, crouch, jump, mouse look, interact ray (E) |
| Test area | `scripts/main.gd`, `scenes/main.tscn` | Code-built road, wrecked truck, forest edge |
| World actors | `scripts/world/` | `SpeakerNpc` (generic catalog-driven NPC), `Interactable` base, `MedicNpc` (GLB, placeholder dialogue), `RoadPatrol` (clock-driven, kills on sight), `CharacterVisual` (GLB loader) |
| HUD | `scripts/ui/hud.gd` | Loop number, clock, prompt, notices, journal (J), generic code keypad (unused for now) |
| Smoke test | `scripts/dev/smoke_test.gd` | Headless only; uses `user://smoke_profile.json`, not the real profile |
| Medic review | `scenes/dev/medic_animation_viewer.tscn` | Standalone; unrelated to gameplay |

### The slice demonstrates

1. Loop reset by day end (05:00 -> 24:00 in 900 s), `K`, death, or `F9` (full profile wipe); all temporary state is rebuilt.
2. Persistent knowledge in `user://meta_profile.json` (versioned JSON, `schema_version` 1).
3. A patrol walks the road at about 06:30, the same every loop. Being seen close up kills the player (loop resets); seeing it from afar teaches `road_patrol_0630`.
4. With that knowledge the medic's dialogue changes (she does not remember loops; only the player's knowledge differs).
5. Farmstead west of the road (cross the road to reach it). Searching the courier's satchel teaches `route_schedule` (evidence that the ambush was planned) and changes the medic's dialogue. Story spine: `GAME_DESIGN.md` 12A (Proposed).
6. Checkpoint at the south end of the road (debug teleport "Checkpoint"). The soldier refuses passage. A letter by the hut teaches `checkpoint_brother`; if learned in an earlier loop, she listens on the next talk. Placeholder; owner-tested.
7. Secret passage: a hatch in the east forest (debug teleport "Passage"). First use teaches `forest_passage`; after that it leads past the checkpoint to an empty area (facility not built yet). Owner-tested.
8. Facility bunker past the checkpoint (debug teleport "Facility"): the door needs the code from a note on the checkpoint hut; inside, orders prove the officer's involvement (`officer_involvement`) and Lena reacts. Not owner-tested.

All content is PLACEHOLDER, not story canon. "Lena Hoffmann" is only the Proposed working name from `CHARACTER_BIBLE.md`.

## Not implemented

Combat, enemies, squad, relationships, dialogue system, objectives, save-slot management, audio, real environment art, protagonist design, any approved character. The medic GLB is not used by gameplay.

## Medic asset

`assets/characters/char_german_medic.glb` (candidate): not approved, no character ID, source author/licence unverified (do not ship until confirmed), rendering/performance unverified. See `docs/MEDIC_ASSET_HANDOFF.md`.

## Next steps

1. Play the ambush slice; decide what the opening really is (story beat is still open for brainstorming).
2. The 12A knowledge chain is complete as placeholders; next, a real location, then the protagonist, then combat/stealth.
3. Owner: test on the high-end PC when ready.

## Backlog

- **Medic walk/run animations look wrong** (owner-tested 2026-12-21: odd leg poses, stiff hopping). The medic follows the player (`MedicNpc`) using the GLB's `Walk` and `Run` clips; idle, follow logic and dialogue are fine. Likely a clip-quality issue in the asset, so it probably needs a fix in Blender or a different locomotion set. Low priority.
- Medic chest/body proportions: needs Blender sculpting (no morph targets in the GLB).
