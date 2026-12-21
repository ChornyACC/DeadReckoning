> **Legacy prototype notes — not the current design authority.** This README describes the older Day 1 prototype and contains retired character names, prototype relationship/intimacy mechanics and old asset advice. For current approved direction and handover, read `README_FIRST.md`, then `GAME_DESIGN.md`, `CHARACTER_BIBLE.md`, `ASSET_BIBLE.md`, `TECHNICAL_ARCHITECTURE.md` and `PROJECT_STATUS.md`. Do not treat legacy names or mechanics below as current canon.

# DEAD RECKONING
### A WWII first-person time-loop game — Day 1 playable prototype (Godot 4.7)

> "Dead reckoning" — navigating by where you've been. Every loop, the world
> forgets. You don't.

The squad is cut off behind enemy lines after an ambush. Death, the pause-menu
button, or simply running out of daylight snaps you back to dawn of Day 1.
What survives: **your skills, your intel, your understanding of the day.**

---

## 1. Project name

**Dead Reckoning** (placeholder name was "WarLoop"). The folder can stay
`WarLoop`. Renaming later = rename in `project.godot` only.

---

## 2. How to run

1. Open Godot 4.7 → Import → select `D:\Godot\WarLoop\project.godot`.
2. Press **F5** (Run Project). It runs with zero external assets.

### Automated smoke test
`scripts/dev/smoke_test.gd` is wired as a permanent autoload but only runs
when the engine is headless — a normal F5 session skips it automatically:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path D:\Godot\WarLoop
```

It verifies the core behaviors (loop on death, forced loop at day end,
relationship gating, intimacy placeholder flow, reset semantics, **player
hitscan damaging enemies**, cheat establish-camp, hitscan physics-step
timing), prints PASS/FAIL per check, and exits 0/1.

### Cheat console (press O, or open from the pause menu)

Dev-only tools for testing features quickly. The game keeps running while
it's open; Esc closes it. Also available in-game, not just headless.
(Earlier builds used backtick; it's now `O` so layouts without that key work.)

| Group | Cheats |
|---|---|
| Time | Jump to Dawn / Noon / Dusk / Night instantly |
| Supplies | +100 ammo · +5 medkits/rations · heal player · god mode |
| Squad | heal all · teleport all to you |
| Relationships | +25 trust all · set trust 90 · grant ALL intimacy flags |
| World / meta | force-establish camp · kill all enemies · +100 XP all skills · wipe meta profile · manual loop reset |

To test the full intimacy chain in one go: `O` → Night → Grant ALL flags →
Trust → 90 → Establish camp → stand at the fire and `E` a comrade ("Sit with
X by the fire") or use the CAMP SITE marker.

### Controls

| Input | Action |
|---|---|
| WASD / mouse | Move / look |
| Shift / Ctrl | Sprint / crouch (crouch = harder to spot) |
| Space | Jump |
| LMB | Fire (8-round mag, semi-auto; enemies take 34/hit, 60 HP) |
| R / F | Reload / use medkit |
| E | Interact (talk, search, bandage, orders, campfire, sit with someone) |
| G / H | "Squad on me" / "Squad hold here" |
| Tab | Objectives panel |
| C | **Stats panel** — your skills + every comrade's HP/trust/intimacy gate |
| Esc | Pause (Resume / **Cheats** / **Manual loop reset** / Quit) |
| K | Manual loop reset (always available) |
| O | **Cheat console** (dev — also reachable from the pause menu) |

---

## 3. Folder structure

```
WarLoop/
├─ project.godot               # autoloads, input map, window config
├─ icon.svg
├─ scenes/
│  └─ main.tscn                # the ONLY scene file — everything else is
│                              # code-built (greybox convention, see §7)
├─ scripts/
│  ├─ main.gd                  # Day 1 bootstrap: builds world + spawns actors
│  ├─ autoload/
│  │  ├─ events.gd             # global signal bus (all cross-system talk)
│  │  ├─ meta_profile.gd       # PERSISTS: skills, intel flags (user:// json)
│  │  ├─ time_manager.gd       # continuous day clock 05:00→24:00, blocks
│  │  ├─ game_state.gd         # volatile per-loop state: inventory, objectives
│  │  ├─ relationship_manager.gd  # trust/flags/intimacy gates per character
│  │  └─ loop_manager.gd       # THE LOOP: death/manual/day-end resets
│  ├─ resources/
│  │  └─ character_data.gd     # CharacterData resource class
│  ├─ player/player.gd         # camera-only FPS controller + shooting
│  ├─ squad/squad_member.gd    # follow/wait/wounded/dead + auto-fire + trust
│  ├─ enemies/enemy.gd         # patrol/alert/search/chase + senses
│  ├─ world/
│  │  ├─ level_builder.gd      # entire map in code, deterministic seed
│  │  ├─ loot_crate.gd         # scavenging (looting skill)
│  │  ├─ camp_site.gd          # establish camp + campfire intimacy window
│  │  └─ civilian.gd           # Marta (future-partner pattern)
│  ├─ ui/hud.gd                # all 2D UI incl. dialogue, pause, intimacy panel
│  └─ dev/smoke_test.gd        # automated test (see §2)
├─ resources/characters/       # .tres per character (harlan, elias, reyes,
│                              # vance, marta)
├─ assets/                     # your imported stuff (see §5)
└─ grok.txt                    # (yours — untouched)
```

---

## 4. The systems, briefly

### Loop (`loop_manager.gd`)
Three triggers, one reset path:
1. **Death** → fade beat (0.9 s) → reload.
2. **Manual reset** → `K` or pause menu → reload immediately.
3. **Day end** → `TimeManager` hits 24:00 → reload (the lenient timer).

Reset order: save meta profile → wipe `GameState` (inventory/objectives/flags)
→ `Relationships.reset_short_term()` (trust snaps to baseline) → reset clock
→ `reload_current_scene()`. Autoloads survive the reload; the scene tree is
rebuilt from scripts.

**Persistence contract:** the *world* forgets (GameState, relationship trust,
NPC flags); the *player* remembers (`MetaProfile` in `user://meta_profile.json`).

### Time (`time_manager.gd`)
Continuous: 15 real minutes = 05:00→24:00. Blocks: Dawn/Morning/Midday/
Afternoon/Dusk/Night. The HUD clock + the sun animation (main.gd) make
daylight *visible* pressure. Night shrinks enemy vision to ~half and opens
the intimacy window.

### Combat / stealth
Hitscan rifle + tracer, 30 m day / 14 m night enemy vision cones, gunshot
hearing at 60 m, crouch ×0.6 visibility, patrol waypoints are deterministic
(fixed RNG seed) so route knowledge is real, learnable progress.

### Trust economy (Day 1 — all reachable, nothing required)

| Source | Trust |
|---|---|
| First contact | +10 |
| Fought beside you | +10 |
| You bandaged them | +18 |
| Shared fire (camp) | +6 |
| Shared food (camp w/ rations) | +6 |
| Intimate scene aftermath | +10 |

Baseline 35. A perfect first run tops out around 67–75 — exactly one partner
(Harlan/Reyes at 65 need the risky/route choices), a smarter run gets Elias or
Vance (55) comfortably. Every gate failure returns a human-readable reason.

### Intimacy framework
`RelationshipManager.check_intimacy_window(id)` requires: **night + camp
established + trust threshold + all `CharacterData.required_flags`** (e.g.
Reyes needs `bandaged_by_player`, Harlan needs `fought_beside`). At night the
campfire offers "Sit with X" for every candidate whose window is open.

**All scene content is a placeholder on purpose**: `GameHUD._show_intimacy()`
displays a fullscreen placeholder panel and `RelationshipManager._run_
intimate_scene_placeholder()` is an empty function with a TODO block
describing the intended structure (dialogue beat → consent check → scene file
→ aftermath). Marta's gate is configured but intentionally unreachable today.

### Meta-skills (`meta_profile.gd`, levels 1–5, 100 XP/level)
- **Looting** — crate search 3.0 s → 1.56 s
- **Quiet movement** — enemy vision vs you ×1.0 → ×0.60
- **First aid** — bandage 2.2 s → 1.1 s (+ medkit XP trickle)
- **Marksmanship** — +0 → +12 damage (35 XP per kill)

---

## 5. Assets (free/open)

**Nothing is required to run.** The prototype greyboxes with primitives.
Recommendations, in order of value:

| Pack | Source | Use |
|---|---|---|
| Kenney *Nature Kit* (CC0) | kenney.nl/assets/nature-kit | replace code-built trees/rocks |
| Kenney *Furniture Kit* / *Fantasy Town Kit* (CC0) | kenney.nl | farmstead + camp props |
| Quaternius *Ultimate Modular Men* / *Military* (CC0) | quaternius.com | squad/enemy meshes |
| Kenney *Impact Sounds* / any CC0 sfx | kenney.nl | gunshots, fire ambience |

Drop packs into `assets/<pack_name>/` and re-point the relevant `_build_*()`
functions in `level_builder.gd` / actor `_build_visuals()` — the layout data
(`LevelBuilder.LAYOUT`) stays the source of truth either way.

**Your existing assets:**
- `assets/Basic Shooter Pack/*.fbx` — Godot 4.7 imports FBX natively (ufbx).
  The animation actions (`rifle run`, `reloading`, `hit reaction`, ...) map
  cleanly onto `SquadMember`/`Enemy` once real meshes exist.
- `assets/*_4k.blend` — Godot needs a Blender path configured for `.blend`
  imports (Editor Settings → Filesystem → Blender). Easier: export the two
  saplings to `.glb` from Blender and drop those in. 4K textures are heavy
  for prototype trees; 1K re-exports recommended.
- Note: the smoke-test headless import currently logs a benign
  "Blender path is invalid" error because of these `.blend` files; ignore it
  or move the blends out of the project until needed.

---

## 6. How to play/test Day 1 (a full first-try walkthrough)

1. **Spawn at the wreckage** (road's south end). Two crates are here (ammo,
   medkit). Elias is just north — `E` to talk (trust +10, objective).
2. **Reyes is east near the third patrol** — dangerous. She starts *near*
   enemies; approach crouched from the treeline. Getting her wounded teaches
   the bandage system (+18 trust, her gate flag).
3. **Harlan is west across the road** in the treeline. Fighting near him sets
   his `fought_beside` flag (+10).
4. **Vance is at the farm (NW)** — furthest walk, but Marta is there: ask
   about patrols (persistent intel: farm road patrol = 6 men at dusk), share
   a ration (+25 with her, future-proofing).
5. **Roadside + barn crates** complete the scavenge objective (3 total).
6. **The hidden camp is NE in the woods** (findable via rock/log clearing +
   CAMP SITE marker). Establish camp with all living, unwounded squad gathered
   → `shared_fire` +6 all, `shared_food` +6 if you still had rations.
7. **Nightfall:** press `C` to check the stats panel — it shows exactly what
   each comrade's intimacy gate is still missing. Windows open at trust 55
   (Elias/Vance) or 65 (Harlan/Reyes). Then `E` a comrade at the fire
   ("Sit with X" / "Share a quiet word") or use the CAMP SITE marker.
8. 24:00 → forced loop, or die anywhere, or press `K`. Loot speed, stealth
   and first-aid XP persist; the next loop should be visibly faster.

---

## 7. Architecture notes & expansion to Days 2–7

**Why code-built scenes?** Player, enemies, world and UI are constructed in
`_ready()` from scripts. For a prototype this is deliberate: zero scene-file
drift, everything diffable, and the loop reset (scene reload) is trivially
correct. When art arrives, convert nodes to real `.tscn`s one at a time —
the scripts already separate *construction* from *behavior* cleanly.

**Expanding to a week** — the hooks are already there:
1. **Day configs**: `LoopManager._start_loop()` always calls
   `TimeManager.reset_day()`. Give TimeManager a `configure(day: int)` fed by
   a `DayConfig` Resource (start hour, weather, spawn table, objectives). The
   loop can then *advance* days instead of always resetting to Day 1.
2. **Per-day objectives**: `GameState._define_objectives()` is data — add
   day-indexed objective sets and a day select in `HUD`.
3. **Persistent relationship arcs**: `RelationshipState.flags` resets, but
   `knows_*` flags already flow into `MetaProfile`. Add an `arc_stage` field
   (persisted) so Day 3 dialogue references Day 1 scenes.
4. **More partners**: copy `civilian.gd`'s pattern (any node + `CharacterData`
   resource + `RelationshipManager` entry). Nothing in the framework assumes
   squad members. Prisoners = new Civilian variant with a fear system.
5. **Content scenes**: replace `RelationshipManager._run_intimate_scene_
   placeholder()`'s dispatch with per-character scene files; gating, pause
   handling and aftermath (`complete_intimate_scene`) are done.
6. **AI**: `Enemy` states and senses are in one file with constant blocks at
   the top — scale by adding Alert levels and shared group "heard" behavior.
7. **Audio**: all gunfire is one signal (`Events.shot_fired`) — hook an
   `AudioStreamPlayer` to it in one place.

**Known prototype shortcuts** (fine for Day 1, revisit later): capsule
collision doesn't shrink when crouching; enemy fire is probability-based, not
raycast; no stamina; no audio; regen caps at 60 HP.
