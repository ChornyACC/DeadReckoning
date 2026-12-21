# DEAD RECKONING — TECHNICAL ARCHITECTURE

**Engine:** Godot 4.7 (`project.godot`); owner runs 4.7.2.
**Status:** Small skeleton implemented 2026-12-21, smoke-tested on Godot 4.8. The design document takes precedence.

## Current systems

| System | File | Owns |
|---|---|---|
| `Events` | `scripts/autoload/events.gd` | Signals only: `loop_ending`, `loop_started`, `knowledge_learned`, `notify`, `prompt_changed` |
| `MetaProfile` | `scripts/autoload/meta_profile.gd` | Persistent knowledge IDs and `loop_index`; JSON at `user://meta_profile.json`, `schema_version` 1 |
| `GameState` | `scripts/autoload/game_state.gd` | Loop-only flags; wiped on reset |
| `TimeManager` | `scripts/autoload/time_manager.gd` | The clock (05:00–24:00 over 900 s); emits `day_ended` once |
| `LoopManager` | `scripts/autoload/loop_manager.gd` | Reset lifecycle; ignores requests while one is running |
| `KnowledgeCatalog` | `scripts/data/knowledge_catalog.gd` | Valid knowledge IDs, titles and journal text |

## Loop reset sequence

`request_reset(reason)` (reasons: `manual`, `day_end`; death will use the same path):

1. Ignore if already resetting.
2. Emit `Events.loop_ending`.
3. `GameState.reset()`, `TimeManager.reset_day()`, unpause.
4. `reload_current_scene()`; the world is rebuilt in code.
5. After one frame: `MetaProfile.loop_index += 1`, save, emit `loop_started`.

## Persistence contract

- **Loop-only:** `GameState`, clock, NPC positions, door open state, player position.
- **Persistent knowledge:** IDs in `MetaProfile`, validated against `KnowledgeCatalog`.
- NPCs never remember loops; only the player's knowledge changes what they say.

## World and interaction

The test world is built in `scripts/main.gd`. Anything the player can use extends `Interactable` (`get_prompt()`, `interact(player)`); the player's ray calls them. NPC routines read `TimeManager.hour`.

## Testing

`scripts/dev/smoke_test.gd` runs only with `--headless`:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path <project folder>
```

It uses `user://smoke_profile.json` and deletes it afterwards, so the real profile is not touched. It checks scene contents, knowledge validation, door gating, single-reset behaviour, persistence across reset, and the day-end reset, then exits 0 or 1. **Not yet run.**

## Planned (not built)

Dialogue nodes, relationship dimensions (only those a character needs), schedules as data, a structured event system, versioned multi-section saves with migration. Introduce each only when a concrete scenario needs it.
