# DEAD RECKONING — TECHNICAL ARCHITECTURE

**Version:** 2.0  
**Status:** Existing prototype statically audited; owner-reported smoke test passed; target architecture proposed  
**Engine:** Godot 4.7 declared by project configuration; README specifies Godot 4.7.2

This document distinguishes the architecture that exists in the supplied project snapshot from the architecture intended for future development.

The Game Design Document takes precedence over technical implementation.

---

## 1. Current project architecture

The supplied project is a code-built Godot prototype.

The main scene is `scenes/main.tscn`. Its root script, `scripts/main.gd`, creates the environment, player, squad, enemies and HUD at runtime.

The world is primarily built by `LevelBuilder`. The prototype uses primitive meshes and collision shapes as fallbacks when external GLB assets are unavailable.

### Current project systems

| System | Current implementation |
|---|---|
| Global events | `Events` autoload |
| Persistent profile | `MetaProfile` autoload |
| Current-loop state | `GameState` autoload |
| Day clock | `TimeManager` autoload |
| Relationships | `Relationships` autoload |
| Loop lifecycle | `LoopManager` autoload |
| Development tests | `SmokeTest` autoload |
| World construction | `LevelBuilder` class |
| Player | `Player` class |
| Enemies | `Enemy` class |
| Squad members | `SquadMember` class |
| Civilians | `Civilian` class |
| Character definitions | `CharacterData` Resources |
| HUD | `GameHUD` class |

These systems exist in the supplied snapshot. Their runtime reliability has not yet been verified.

## 2. Autoload responsibilities as implemented

### Events

File: `scripts/autoload/events.gd`

Central signal bus used for communication between systems.

Examples include player death, day ending, loop events, objective completion, relationship changes, UI notifications and time changes.

Retain the signal-bus approach where it provides useful decoupling.

### MetaProfile

File: `scripts/autoload/meta_profile.gd`

Stores persistent player progression.

Current data includes:
- Skill XP.
- Meta flags representing discovered information.

Save location:

`user://meta_profile.json`

The profile is loaded on startup and saved when meta flags change or a loop begins.

The existing skill progression is legacy prototype functionality. The new game design prioritizes knowledge rather than XP progression. Skills may remain as a secondary system if they serve the final design.

### GameState

File: `scripts/autoload/game_state.gd`

Stores temporary loop state.

Current data includes:
- Ammunition.
- Medkits.
- Rations.
- Loot count.
- Temporary flags.
- Objective completion.

Its reset method restores supplies and clears temporary flags and objective completion.

The current objectives are legacy camp/squad objectives and should not dictate the new game design.

### TimeManager

File: `scripts/autoload/time_manager.gd`

Manages the current day's continuous clock.

Current prototype configuration:
- Start: 05:00.
- End: 24:00.
- Real-time duration: 900 seconds.
- Time blocks: dawn, morning, midday, afternoon, dusk and night.

The end of the day emits a signal that triggers a loop reset.

### Relationships

File: `scripts/autoload/relationship_manager.gd`

Loads five legacy CharacterData resources:
- Harlan.
- Elias.
- Reyes.
- Vance.
- Marta.

Stores temporary relationship state such as trust, fear, attraction, mood and flags.

Temporary relationship state resets to the resource baseline each loop.

Flags beginning with `knows_` are also written to MetaProfile. The current system does not yet provide a complete general-purpose knowledge API.

The existing intimacy-window and scene-placeholder implementation is legacy prototype functionality. It must not be treated as approved final narrative content.

### LoopManager

File: `scripts/autoload/loop_manager.gd`

Coordinates the loop lifecycle.

Current reset sequence:

1. Receive death, day-end or manual reset request.
2. Reject duplicate reset requests.
3. Display a short reset transition.
4. Save MetaProfile.
5. Reset GameState.
6. Reset temporary relationship state.
7. Reset TimeManager.
8. Unpause the scene tree.
9. Reload the current scene.
10. Increment the loop counter and emit the loop-started signal.

Scene reload recreates the player, squad, enemies, environment and HUD.

This is a useful prototype foundation. Before expanding it, define and test a formal reset contract for every persistent and temporary data category.

### SmokeTest

File: `scripts/dev/smoke_test.gd`

Registered as an autoload in `project.godot`.

It runs only when the engine reports headless mode. The test script checks boot state, actor counts, relationship gating, loot, shooting, camp interaction, death reset, day-end reset and meta progression.

The owner reported a passing headless smoke test on 2026-12-18 using Godot 4.7.2 stable. This agent did not independently execute the test. The test is designed to terminate the process with exit code 0 on success and 1 on failure. It mutates the persistent profile, so back up/restore `user://meta_profile.json` when running repeatedly.

## 3. Current scene and world construction

Main scene:

`scenes/main.tscn`

Main bootstrap:

`scripts/main.gd`

World builder:

`scripts/world/level_builder.gd`

The current builder uses a fixed random seed and a layout approximately 200 × 200 metres.

The supplied snapshot includes:
- Ambush wreckage and player spawn.
- Farmhouse and barn.
- Forest and deterministic tree placement.
- Patrol routes.
- Five loot crates.
- One civilian, Marta.
- A camp site.
- Six enemies.
- Four squad members.

Most of the geometry is generated in code.

The environment is a greybox prototype, not a finished production environment.

## 4. Current character data

Character resource script:

`scripts/resources/character_data.gd`

Character resources:

`resources/characters/`

Existing resources:
- `harlan.tres`
- `elias.tres`
- `reyes.tres`
- `vance.tres`
- `marta.tres`

The main script spawns the four squad resources as squad members. The civilian resource is used by the civilian system.

There is currently no dedicated protagonist CharacterData resource in the supplied snapshot.

These character resources are legacy prototype content. Their IDs and data must be reviewed before they are replaced or reused.

## 5. Current asset handling

The supplied archive does not contain an `assets/` directory.

Scripts attempt to load character models and props from paths such as:

- `res://assets/characters/`
- `res://assets/props/`

The world builder, squad member, civilian and camp systems include fallback behavior for missing assets.

This allows the prototype to use primitive geometry without production models.

Do not mistake these fallback objects for approved visual assets.

The `dev/` directory contains Blender scripts, diagnostic logs, generated previews and related development material. The previous character attempts are discarded as visual designs.

### Current external character-source evaluation

A user-supplied Blender source archive and a separate texture archive were inspected. The blend contains Character Creator-style body/eye/teeth/tongue naming and a rig name, but the original absolute Windows texture paths are unavailable. A combined source bundle preserves the original folder trees. No Blender inspection, path repair, rig validation, GLB export or Godot import has been completed. This is an asset-production task and does not change the current runtime architecture. See `ASSET_BIBLE.md` and `PROJECT_STATUS.md`.

## 6. Proposed target architecture

The future architecture should preserve useful prototype systems while introducing clearer separation of responsibilities.

### MetaProfile

Owns persistent player knowledge and long-term progression.

Intended data:
- Discovered knowledge IDs.
- Character dossiers.
- Known passwords and procedures.
- Discovered locations and routes.
- Persistent story flags.
- Authored permanent milestones.
- Save schema version.

Skill progression, if retained, is secondary.

### GameState

Owns current-loop state:
- Current time.
- Temporary inventory.
- Health and temporary injuries.
- Current objectives.
- Temporary world changes.
- NPC runtime states.
- Temporary relationship attitudes.
- Daily event state.

### LoopManager

Owns reset orchestration.

It must:
- Prevent duplicate resets.
- Commit eligible discoveries.
- Reset temporary state.
- Rebuild the world consistently.
- Restore NPC routines.
- Restore the player start state.
- Notify dependent systems.

Death and day-end must use the same reset lifecycle with different reasons.

### KnowledgeManager

A proposed new system.

Responsibilities:
- Validate knowledge IDs.
- Record discoveries.
- Check prerequisites.
- Expose knowledge queries.
- Notify dialogue and objectives.
- Integrate with MetaProfile.
- Provide structured journal data.

Do not create a large generic framework before the first knowledge-driven scenario requires it.

### RelationshipManager

Owns temporary relationship state and authored permanent milestones.

It should not become a universal romance meter.

It should support character-specific relationship dimensions and conditions.

### TimeManager

Remains the authoritative in-world clock.

NPC schedules and daily events should query the same clock.

### WorldManager

A proposed coordination layer for:
- Authored location loading.
- World construction.
- Spawn configuration.
- Environmental dressing.
- Runtime world state.

Do not add it merely to rename the existing LevelBuilder. Introduce it when a clear responsibility boundary is needed.

### Events

Continue using signals for decoupled communication.

Systems must retain clear ownership of their data rather than using signals as a substitute for state management.

## 7. Data architecture

Prefer typed Godot Resources for authored content.

Suggested definitions:

### CharacterDefinition
- Stable ID.
- Display name.
- Adult age where relevant.
- Faction.
- Role.
- Biography.
- Personality.
- Motivations.
- Schedule reference.
- Appearance reference.
- Dialogue reference.
- Relationship profile.

### KnowledgeDefinition
- Stable ID.
- Category.
- Title.
- Description.
- Source.
- Persistence policy.
- Prerequisites.
- Effects.

### EventDefinition
- Stable ID.
- Time window.
- Location.
- Participants.
- Prerequisites.
- Variation rules.
- Persistence policy.
- Outcomes.

### DialogueNode
- Stable ID.
- Speaker ID.
- Text.
- Choices.
- Conditions.
- Effects.

Validate IDs and references. Avoid arbitrary script execution from authored data.

## 8. Persistence contract

Every data category must declare whether it is:

- Loop-only.
- Persistent player knowledge.
- Persistent story milestone.
- Explicitly persistent relationship outcome.

NPC memories normally reset. Player knowledge persists.

A relationship outcome must not persist simply because a temporary trust value was high.

## 9. Save architecture

The existing MetaProfile uses JSON under `user://`.

Future save data should be versioned.

Suggested save sections:
- Schema version.
- Campaign ID.
- World seed.
- Loop index.
- Meta profile.
- Knowledge IDs.
- Persistent story flags.
- Relationship milestones.
- Settings.

Define migration and recovery behavior before expanding the save format.

## 10. Testing requirements

The existing smoke test should be retained and expanded.

Required tests include:

- Project boots successfully.
- Player and world spawn correctly.
- Death triggers exactly one reset.
- Day-end triggers the same reset lifecycle.
- Persistent knowledge survives reset.
- Temporary inventory resets.
- Temporary NPC attitudes reset.
- Named NPC identity remains stable.
- NPC schedules restart correctly.
- Knowledge unlocks dialogue.
- Knowledge unlocks an alternative route.
- Critical progression is not broken by procedural variation.

The test suite must be run in the actual Godot version used by the project.

## 11. Migration strategy

Do not rewrite the project all at once.

Recommended sequence:

1. Run the existing project and smoke tests.
2. Record current errors and working behavior.
3. Identify reusable systems.
4. Define the persistent/temporary data contract.
5. Reconcile character IDs and data.
6. Introduce structured knowledge progression.
7. Replace obsolete objectives and prototype-specific behavior.
8. Build approved assets and integrate them incrementally.
9. Expand authored environments and events.
10. Add tests for every major new system.

Preserve recoverable versions before destructive changes.

## 12. Current audit limitations

This architecture update is based on static inspection of the supplied `WarLoop.zip`.

The project has not been executed during this audit. The exact runtime engine version, import state, compilation status and smoke-test results remain unverified.

Do not claim that any test passed until it has been run.

## 13. Agent workflow

Before implementation:

1. Read `README_FIRST.md`.
2. Read `GAME_DESIGN.md`.
3. Read `CHARACTER_BIBLE.md`.
4. Read `ASSET_BIBLE.md`.
5. Read this document.
6. Read `PROJECT_STATUS.md`.
7. Inspect the actual project and current engine version.
8. Report risks and propose a small implementation task.

After implementation, report:
- Files created.
- Files modified.
- Systems affected.
- Tests performed.
- Test results.
- Known limitations.
- Documentation requiring updates.

## 2026-12-19 character asset work (superseded)

An initial unrigged medic blockout was created on this date. It was superseded by the textured/skinned candidate integrated on 2026-12-21 and has been removed from the active project. See the 2026-12-21 integration note below.

## 2026-12-21 — Medic visual asset integration

`CharacterData` now has optional `visual_asset_id`. `SquadMember._attach_glb_visual()` loads `res://assets/characters/<visual_asset_id>.glb` when the field is non-empty and otherwise retains the previous `data.id` path behavior. The current medic resource keeps internal relationship ID `reyes` and sets `visual_asset_id = "char_german_medic"`; this preserves existing dialogue/relationship lookups while using the new production candidate mesh. A standalone review scene lives at `scenes/dev/medic_animation_viewer.tscn` and is intended to be run with F6 in Godot 4.7.2. The review scene does not change the main project startup scene.

The candidate GLB contains 12 animation clips. They are not yet wired into gameplay state transitions; the standalone viewer is for owner review only. The GLB structure and animation data were inspected, but Godot editor import/render/playback have not been independently executed in this environment.
