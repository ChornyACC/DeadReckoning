# DEAD RECKONING — NEW AGENT HANDOFF

**Updated:** 2026-12-21

## Read first

`README_FIRST.md`, `GAME_DESIGN.md` (currently truncated on disk; ends under "Normally persistent"), `CHARACTER_BIBLE.md`, `ASSET_BIBLE.md`, `TECHNICAL_ARCHITECTURE.md`, `PROJECT_STATUS.md`, `CHANGELOG.md`.

## Situation

- The earlier prototype was based on a different game and was deleted on 2026-12-21, including the `reyes` medic character. Do not bring it back.
- A small new vertical slice exists (loop, persistent knowledge, clock, one NPC, one locked door). It was written without Godot available and is untested.
- The owner develops on a company PC and tests on another PC with a better GPU. The owner pulls the repo there and reports results.

## Working rules

- Stay inside this repository folder. Do not touch anything outside it other than Godot-related files the owner points to, and do not change git remotes.
- Distinguish unverified code from tested code. Do not claim a test passed unless the owner reports it.
- Do not change design canon silently; mark ideas Proposed/Open.
- Update `PROJECT_STATUS.md` and `CHANGELOG.md` at the end of each session.

## Medic asset

`assets/characters/char_german_medic.glb` is an unapproved candidate with an unverified source licence; it is used only by `scenes/dev/medic_animation_viewer.tscn`. Details in `docs/`.
