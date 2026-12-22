# DEAD RECKONING

## Game Design Document & Single Source of Truth

**Version:** 1.0\
**Status:** Production baseline / proposed decisions\
**Engine:** Godot 4.x (confirm exact installed minor version before
implementation)\
**Genre:** Narrative-driven first-person shooter, time-loop mystery,
immersive exploration\
**Setting:** Fictional rural Soviet region, Eastern Front, 1943\
**World structure:** Small, dense, interconnected locations\
**Visual direction:** Realistic, cinematic, historically grounded

------------------------------------------------------------------------

## 1. Project vision

Dead Reckoning is a first-person, narrative-driven WWII game about a
German soldier trapped behind enemy lines in the Soviet Union. The
player experiences the same day repeatedly. Death or the end of the day
resets the physical world, but the protagonist retains memories and
knowledge.

The central progression fantasy is not simply becoming stronger. It is
becoming more capable because the player understands people, places,
routines, events, secrets and consequences.

**Core principle: The world repeats. The player's understanding
evolves.**

The game should combine: - First-person combat and tactical
encounters. - Exploration and environmental storytelling. -
Knowledge-driven progression. - Meaningful NPCs with independent
motivations and routines. - Relationships based on trust, respect and
choices. - Multiple ways to approach important objectives. - A mystery
surrounding the temporal loop.

## 2. Historical and narrative direction

The setting is a fictional rural Soviet region on the Eastern Front in
1943. The protagonist is a German Wehrmacht soldier separated from his
unit after an ambush behind enemy lines.

Use historically grounded architecture, equipment, clothing, weapons,
vehicles, materials and environmental details. Avoid anachronisms unless
deliberately justified by the temporal mystery.

The narrative should portray the historical setting with seriousness.
German soldiers are individuals, not glorified propaganda figures. The
story should acknowledge occupation, civilian suffering, fear,
complicity and the consequences of military violence. Soviet soldiers
and civilians must have agency, motivations, relationships and personal
histories; they must not exist merely as targets or rewards.

The tone combines military drama, psychological mystery, historical
fiction, suspense, human relationships and moral ambiguity.

## 3. World structure

Prioritize a compact but dense map over a large empty open world. The
existing approximately 200 x 200 metre prototype is a starting blockout,
not a fixed final size.

Potential interconnected locations: 1. Ambush and wreckage site. 2.
Rural village. 3. Farmstead. 4. Dense forest. 5. Military checkpoint. 6.
Military facility. 7. Underground passage or bunker. 8. Railway or
communications installation.

Major landmarks, routes and story-critical locations should be
handcrafted and consistent between loops. Some routes and interactions
should initially be inaccessible, becoming available through knowledge,
evidence, relationships or timed opportunities.

## 4. Core gameplay loop

1.  The player wakes at the beginning of the day.
2.  NPCs begin their daily routines.
3.  The player explores, investigates, talks, fights and discovers
    information.
4.  The player makes choices that influence events.
5.  The player dies or the day ends.
6.  Temporary world state resets.
7.  Persistent knowledge remains.
8.  The next loop offers new approaches.

A loop should be valuable even if the player does not reach the main
objective. Discovering a password, learning a routine or understanding a
character can be meaningful progress.

### Reset triggers

-   Player death.
-   End of the repeating day.

Manual reset is a development/debug feature, not a normal progression
shortcut. The day initially runs from dawn to midnight; exact real-time
duration is configurable.

### Normally reset

-   Health and temporary injuries.
-   Temporary inventory, ammunition and collected loot.
-   Enemy and NPC positions.
-   Temporary AI alert states.
-   Daily event states.
-   Temporary world changes.
-   Temporary relationship/trust values.
-   Current objectives and transient mission state.

### Normally persistent

-   Discovered facts and secrets.
-   Learned passwords and procedures.
-   Known patrol schedules and event timings.
-   Discovered locations and alternative routes.
-   Character dossiers and known personal histories.
-   Permanent story discoveries and milestones.
-   Knowledge-unlocked dialogue and interaction options.
-   Explicitly earned permanent relationship milestones, where authored.

Do not assume all progression categories persist automatically. Each
data field must declare its reset/persistence policy.

## 5. Knowledge progression

Knowledge is the primary narrative progression system. Conventional
skills may exist as secondary progression, but XP grinding must not be
the main way the player advances through the story.

### Knowledge categories

-   **Character:** history, family, motivations, fears, loyalties,
    secrets.
-   **World:** hidden passages, building layouts, entrances, caches,
    routes.
-   **Military:** patrol schedules, guard rotations, passwords,
    procedures.
-   **Events:** meetings, deliveries, movements, attacks, opportunities
    to intervene.
-   **Evidence:** documents, objects, testimony and deductions that
    support conclusions.

Every discovery has a stable unique ID, category, source, description,
persistence policy and optional prerequisites/effects.

Knowledge should unlock possibilities, not guarantee success. A
character can still reject the player, and a password may only work
under the right circumstances.

### Knowledge journal

Provide: - Character dossiers. - Discovered secrets. - Known passwords
and procedures. - Map annotations. - Important events and schedules. -
Evidence and deductions. - Unlocked dialogue topics. - Discovered
routes.

Store structured facts, not only free-form journal prose.

## 6. Characters and relationships

Important NPCs are authored characters with consistent identity and
appearance. Background NPCs may be procedurally varied from approved
components and templates.

Each important character should have: - Stable ID, name and adult age
where romance is possible. - Background and personal history. -
Personality, motivations and values. - Faction/role and relationships
with others. - Daily schedule and location logic. - Dialogue topics and
conditional responses. - Secrets and discoverable knowledge. -
Appearance, clothing, equipment and animation references.

### Relationship model

Do not reduce relationships to one attraction score. Model relevant
dimensions such as trust, respect, cooperation, fear, resentment and
loyalty where appropriate. Not every character needs every dimension.

Distinguish: 1. Temporary attitudes during the current loop. 2.
Persistent player knowledge about the character. 3. Permanent narrative
milestones. 4. Explicitly persistent relationship outcomes.

NPCs generally do not remember previous loops. The protagonist does. The
player can use remembered information to change conversations and
decisions. Characters who perceive the loop may exist only as
intentional, carefully authored story exceptions.

Friendship, cooperation and optional romance should develop naturally
through character-specific choices. Romance-capable characters must be
adults. Relationships must preserve character agency and consent. The
initial production scope does not require explicit sexual content.

## 7. Example knowledge-driven scenario

**First loop:** The player encounters an adult Soviet female soldier
guarding a checkpoint. She distrusts the player and refuses passage. The
player dies before reaching the facility.

**Second loop:** The player remembers that her brother is stationed at a
northern communications post. Mentioning this unlocks a different
conversation. She may become more willing to listen, but success is not
automatic.

**Third loop:** The player explores the forest and discovers an old
underground passage bypassing the checkpoint. They also learn a facility
password.

**Fourth loop:** The player can enter the facility using the password,
bypass the checkpoint, or return to help the checkpoint soldier with a
personal problem. Helping her opens a different storyline.

The same objective should support several reasonable approaches: combat,
stealth, exploration, negotiation, deception, knowledge and
relationships. No single approach should be mandatory where alternatives
are plausible.

## 8. Combat and FPS design

Combat is important but not the only meaningful activity.

Features may include: - First-person movement and interaction. -
Period-appropriate firearms and equipment. - Reloading, ammunition and
weapon handling. - Enemy perception, line of sight and alert states. -
Patrols, investigation, searching and combat. - Squad interactions. -
Damage, healing and medical supplies. - Consequences for violence.

Suggested enemy AI states: Idle, Patrol, Suspicious, Investigating,
Searching, Alerted, Combat, ReturningToPatrol.

AI should be learnable and legible. Patrol knowledge should be useful.
Killing characters should not become an effortless progression farm.

## 9. Procedural generation principles

Procedural systems provide controlled variation without breaking
narrative continuity.

### Environment

Use handcrafted locations and modular asset kits, then procedurally
place approved environmental dressing: vegetation, rocks, debris,
furniture, small props and minor details. Major buildings, roads,
landmarks, secret passages and story-critical spaces remain stable.

### NPCs

Background NPCs may vary through approved face/body presets, hairstyles,
clothing, equipment, names and personality templates. Named characters
retain stable identity and appearance.

### Events

Daily events can vary within authored constraints: patrol variations,
visits, delayed deliveries, civilian movements and guard changes.
Story-critical events must have deterministic prerequisites and must not
invalidate required knowledge.

### Seeds

Separate deterministic seeds for: - World geography. - Environmental
decoration. - Daily events. - Background NPC variation. - Loot
placement.

The underlying geography seed remains stable across loops. Variation
must never invalidate information required for progression.

## 10. Asset production and visual direction

Use a consistent realistic WWII art direction: - Believable human
anatomy and faces. - Historically appropriate uniforms and equipment. -
Natural materials and wear. - Consistent scale and proportions. -
Grounded lighting and atmosphere. - No mixing of unrelated art styles.

Use a mixture of licensed purchased assets, free licensed libraries,
Blender-made assets and AI-assisted concepts/asset workflows.
AI-generated concept images are not automatically production-ready 3D
assets.

Main characters need dedicated reference sheets and consistent models.
Background NPCs should use reusable modular components.

Preferred interchange format: GLB/glTF. Confirm materials, skeletons,
scale, texture sizes and licensing before integration.

## 11. Technical direction

Godot is the engine. Confirm the exact installed Godot 4.x minor version
before implementation; do not assume a version from this document.

Build independent systems with clear interfaces. Use structured data for
characters, dialogue, knowledge, events and items. Avoid putting the
entire game into one large script or excessive global singletons.

Suggested responsibilities: - **MetaProfile:** persistent knowledge and
milestones. - **GameState:** temporary current-loop state. -
**LoopManager:** reset lifecycle and orchestration. - **TimeManager:**
day clock and scheduled events. - **KnowledgeManager:** discovery API
and prerequisites. - **RelationshipManager:** current attitudes and
persistent milestones. - **WorldManager:** world construction and
current world state. - **Events:** signal bus, if useful.

These may be nodes, resources or services; do not make every
responsibility an autoload by default.

## 12. Initial vertical slice

Build one complete scenario, not a huge world.

### Environment

Ambush wreckage, forest, farmstead, village, checkpoint, military
facility and one secret passage.

### Characters

-   One playable German soldier.
-   Three or four German squad members.
-   One important Soviet female checkpoint soldier.
-   Two to four other meaningful civilian or soldier characters.
-   Several background NPCs.

### Required gameplay demonstration

1.  FPS movement and combat.
2.  NPC interaction and dialogue.
3.  At least one NPC routine.
4.  One meaningful relationship arc.
5.  Persistent knowledge journal.
6.  A discoverable secret.
7.  An alternative route.
8.  Death and reset.
9.  A second loop with new dialogue or gameplay possibilities.
10. More than one viable approach to the scenario's objective.

The vertical slice is not complete merely because the player can
respawn. It is complete when knowledge survives a reset and unlocks a
genuinely different choice.

### 12A. Proposed story spine for the slice (not approved canon)

Status: **Proposed** by the owner on 2026-12-21 (spine B, traitor option 1). All names,
places and lines are placeholders until approved.

-   **Premise:** the ambush was not an accident. The attackers waited at the right
    bend, so someone gave away the convoy route.
-   **Culprit (slice answer):** a German officer who is not part of the squad. No
    squad member is compromised in the slice.
-   **Loop hint:** the player gets one small, unexplained hint about why only he
    remembers the day (for example a stopped watch or a radio tone at the same
    moment each loop). The slice does not explain the loop.
-   **Structure:** ambush site (06:30 road patrol) -> forest -> farmstead (a dead
    courier's satchel with a route schedule marking the convoy) -> checkpoint (a Soviet
    soldier whose brother serves at a northern communications post) -> secret forest
    passage -> facility, where the officer's involvement is proven.
-   **Knowledge chain to demonstrate:** patrol timing -> safe window off the road;
    satchel -> Lena's dialogue about a planned ambush; the checkpoint soldier's
    brother -> a different checkpoint conversation; passage location and facility
    password -> a second route past the checkpoint.

### 12B. Proposed later twist: two other loopers (not approved canon, not for the slice)

Status: **Proposed** by the owner on 2026-12-22, recorded so it is not forgotten.
Nothing here is decided or scheduled; do not implement it yet.

-   **Beat:** after a while the player realises something is off with the loops, then
    learns that two other people are looping with him.
-   **Looper A:** a girl who is neutral toward the player and romanceable.
-   **Looper B:** someone whose interests oppose the player's.
-   **Open questions:** who they are (existing squad/Soviet/civilian characters or new
    ones); how the player first notices; whether they keep knowledge the way the player
    does; whether the 12A loop hint is related; how it fits the 12A culprit.
-   **Canon impact:** this changes the confirmed rule that only the protagonist
    normally remembers previous loops (Section 3 and the 2026-12-18 changelog). Treat
    that rule as unchanged until the owner approves this twist.
-   **Design note for later:** looper memory would need its own persistent data,
    separate from NPC state that resets every loop.

## 13. Production phases

1.  **Audit and architecture:** inspect existing project, separate
    persistent/temporary data, define data structures and reset
    contract.
2.  **Visual foundation:** establish art bible, asset library, lighting
    and environment workflow.
3.  **Character pipeline:** protagonist, squad, checkpoint character,
    rigs and animations.
4.  **Knowledge gameplay:** journal, discoveries, conditional dialogue
    and alternative routes.
5.  **Time loop:** full reset lifecycle and persistence tests.
6.  **Procedural systems:** environment dressing, background NPCs,
    encounters and controlled event variation.
7.  **Polish:** audio, animation, facial expression, environmental
    storytelling, performance and accessibility.

## 14. Migration from the existing prototype

The existing prototype is a starting point, not a constraint. The
supplied snapshot documents MetaProfile, GameState, LoopManager,
TimeManager, RelationshipManager, Events, LevelBuilder, player/enemy
scripts, CharacterData resources and a code-built environment.

Audit before replacing: - Retain useful persistent storage concepts in
MetaProfile, but prioritize structured knowledge. - Retain temporary
loop-state separation in GameState. - Retain LoopManager as the reset
entry point; formalize its reset contract. - Retain TimeManager's clock
and expand it for NPC schedules. - Retain the signal-bus approach if
Events is useful. - Rework RelationshipManager around character-specific
relationships and authored milestones. - Gradually replace primitive
LevelBuilder geometry with modular environment scenes. - Expand
CharacterData into structured character definitions.

Review existing character IDs, names, relationship flags, survival/camp
objectives and tests. Do not assume legacy content is canonical. The old
survival/camp loop must not dictate the new core gameplay loop.

## 15. Rules for AI coding agents

1.  Read this document before changing the project.
2.  Do not silently change genre, setting, visual direction or core
    loop.
3.  Do not turn the game into a conventional survival-crafting game.
4.  Do not make XP grinding the primary narrative progression.
5.  Do not randomize the entire world every loop.
6.  Do not change named NPC identities between loops.
7.  Do not make ordinary NPCs automatically remember previous loops.
8.  Do not erase persistent knowledge on death.
9.  Do not make combat the only solution to objectives.
10. Do not put all generation logic in one enormous script.
11. Label placeholders as placeholders.
12. Inspect dependencies before replacing existing systems.
13. Preserve recoverable versions before destructive changes.
14. Make small, testable implementation steps.
15. Run relevant tests after modifying core systems.
16. Report files created and modified.
17. Report limitations and unfinished functionality.
18. Confirm the project's actual Godot version.
19. Use structured data for characters, knowledge, events and dialogue.
20. Ask before changing a major design decision in this document.

### Required agent report

-   What was implemented.
-   Files created.
-   Files modified.
-   Existing systems affected.
-   Tests performed and results.
-   Known limitations.
-   Suggested next task.

## 16. Definition of success

The player enters a world they do not understand. They meet people they
cannot immediately trust. They encounter situations they cannot
initially solve. They explore, investigate, fight, talk and make
mistakes.

They die.

They wake up again.

But now they know a name, a password, a secret, a routine, a weakness or
a personal story. They return to the same place and discover that the
situation is no longer the same, because they are no longer the same
person who experienced it the first time.

**The world repeats. The player's understanding evolves.**
