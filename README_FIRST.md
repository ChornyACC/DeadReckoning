# DEAD RECKONING — PROJECT GUIDE

## Purpose

This document explains how to work on the Dead Reckoning project and identifies the authoritative project documents.

The Godot project folder is currently named `WarLoop`. The game is called **Dead Reckoning**.

## Read these documents before working

All documents are located in the project root, next to `project.godot`.

| Document | Responsibility |
|---|---|
| `GAME_DESIGN.md` | Game vision, setting, gameplay, story structure and approved design decisions |
| `CHARACTER_BIBLE.md` | Character identities, biographies, appearances and relationships |
| `ASSET_BIBLE.md` | Visual direction, asset requirements and production pipeline |
| `TECHNICAL_ARCHITECTURE.md` | Godot systems, data structures and implementation contracts |
| `PROJECT_STATUS.md` | Current progress, completed work, known problems and next tasks |
| `AGENT_HANDOFF.md` | Concise startup brief for a fresh development agent |
| `CHANGELOG.md` | Important project decisions and changes over time |

## Document authority

- `GAME_DESIGN.md` is authoritative for the intended game and gameplay.
- `CHARACTER_BIBLE.md` is authoritative for character canon.
- `ASSET_BIBLE.md` is authoritative for visual and asset production standards.
- `TECHNICAL_ARCHITECTURE.md` is authoritative for approved technical architecture.
- `PROJECT_STATUS.md` describes what has actually been completed or remains unfinished.
- `CHANGELOG.md` records important decisions and changes.

If documents conflict, do not silently choose one or rewrite a major decision. Report the conflict and ask for clarification.

## Important project rules

1. Distinguish approved decisions from proposals and undecided ideas.
2. Never silently change established game or character canon.
3. Never claim a feature is implemented unless it exists in the project.
4. Distinguish working functionality from prototypes, placeholders and untested code.
5. Do not reintroduce code from the removed legacy prototype; it was based on a different game.
6. Do not treat old prototype characters or discarded asset attempts as approved content.
7. Update the relevant documentation whenever an important decision or implementation milestone changes.
8. Keep `PROJECT_STATUS.md` current so another development agent can continue without relying on previous conversations.
9. Record important design and architecture changes in `CHANGELOG.md`.
10. Before making destructive code or asset changes, inspect dependencies and preserve recoverable versions.

## Current creative direction

The game is a realistic, cinematic, historically inspired narrative-driven first-person game set on the Eastern Front in 1943.

The protagonist is an ordinary German male soldier who experiences a repeating day. He alone remembers previous loops. NPCs and the world reset, while his knowledge and memories persist.

His main squad consists of four female German soldiers. Relationships and storylines are not restricted to his squad or faction. Soviet soldiers and local civilians can also become important friends, allies or optional romantic interests.

The all-female German squad is an intentional creative premise. Do not attempt to remove or explain it away.

The detailed design and character documents take precedence over this short summary.

## Latest handoff snapshot — 2026-12-21

- The textured/skinned medic candidate is integrated at `assets/characters/char_german_medic.glb`; it includes 12 animation clips and embedded textures.
- Open `scenes/dev/medic_animation_viewer.tscn` in Godot 4.7.2 and press F6 to inspect and audition animations.
- The old prototype (a different game) and the `reyes` character were removed on 2026-12-21; the project was rebuilt as a small knowledge-first vertical slice (see `PROJECT_STATUS.md`).
- The medic GLB is not wired into gameplay; it is only used by the review scene.
- The obsolete unrigged medic blockout and generator have been removed.
- Godot editor/runtime verification remains pending; this work environment could inspect the GLB and update project files but could not launch Godot.
- The candidate is not approved canon. The source model's author/licence and redistribution rights remain unverified.
- See `PROJECT_STATUS.md`, `docs/MEDIC_ASSET_HANDOFF.md`, `docs/ANIMATION_LIST.md`, `docs/RIG_NOTES.md` and `docs/EXPORT_NOTES.md`.

## Working with development agents

At the beginning of a new development session, an agent must:

1. Read all six project documents.
2. Inspect the current Godot project and its actual version.
3. Read the current project status and changelog.
4. Identify what is implemented, incomplete, obsolete or broken.
5. Ask before changing major design decisions.
6. Work in small, testable steps.
7. Report modified files, test results and remaining issues.
8. Recommend documentation updates when work or decisions change.

Do not assume that a previous agent's conversation is available. The project documents must contain the information needed to continue.

## Documentation workflow

The project owner maintains the files in the Godot project.

When an important decision or milestone occurs, the assisting agent must provide:

- The exact filename to update.
- Whether to replace the entire file or add a specific section.
- The complete replacement text or exact insertion.
- Any other files that must be updated at the same time.

Do not leave the project owner guessing what needs to be changed.

The documentation is the project's long-term source of truth. Conversation history is not a substitute for it.