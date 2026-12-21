# DEAD RECKONING — CHARACTER BIBLE

**Version:** 2.0  
**Status:** Character framework established; individual designs mostly open

This document defines character canon, character-writing principles, relationships and the process for creating named characters.

Character ideas are not automatically canon. Each character detail must be marked as Established, Proposed, Open or Deprecated.

---

## 1. Character principles

Every important character should feel like a person with a life beyond the protagonist.

Characters need:

- A distinct identity and recognizable appearance.
- Personal history.
- Goals independent of the protagonist.
- Values, fears and motivations.
- Relationships with other characters.
- A daily routine or believable reason for their location.
- Knowledge they may reveal or conceal.
- Reasons to cooperate, refuse, lie, disagree or change their mind.

Characters should not exist merely as quest dispensers, romance rewards or exposition devices.

## 2. Established protagonist concept

The protagonist is an ordinary adult male German soldier in 1943.

Established facts:

- He is German.
- He is a soldier.
- He experiences the repeating day.
- He alone remembers previous loops under normal circumstances.
- He can use retained knowledge to change future interactions.
- His personality and personal history should leave room for player agency.

Open details:

- Name.
- Exact age.
- Home region.
- Military role and experience.
- Family and personal history.
- Personality and beliefs.
- Circumstances surrounding the initial loop.

His visual design must feel like an ordinary soldier, not an exaggerated action hero.

## 3. German squad

The protagonist's main squad consists of four adult female German soldiers.

This is an established creative premise.

Each squadmate must have a distinct role, appearance, personality, background, motivations and relationship with the rest of the squad.

### Initial proposed lineup

These are creative starting points, not approved final character designs.

| Working name | Proposed role |
|---|---|
| Greta Müller | Sharpshooter |
| Lena Hoffmann | Medic |
| Elise Keller | Radio operator |
| Franziska Weber | Machine gunner |

Names, roles, ages, histories and appearances remain open until individually approved.

The squad should have internal relationships and disagreements independent of the protagonist.

## 4. First squad character visual exploration — Medic

**Status: Visual direction approved for exploration; identity, name and final canon remain open.**

The first character to develop as a visual foundation is the squad medic. The owner approved exploring a realistic adult woman with a naturally feminine, attractive but believable appearance: delicate yet softly angular facial structure, hazel-green eyes, freckles, chestnut-brown long hair arranged in a practical thick braid with a few loose strands, and a warm approachable expression. The intended physique is fit and healthy rather than exaggerated.

The target clothing is a worn, historically grounded 1943 field uniform in muted grey-green tones, practical boots, field helmet and a medical satchel with historically appropriate medical markings. Avoid modern glamour styling. This is a visual brief, not a completed identity or a final historically validated uniform specification.

The user-supplied `Business Girl` Blender source is being evaluated as a possible technical base mesh only. It is not the character design, and it has not yet passed visual, topology, rig or material validation. The source's modern business clothing is not to be retained as the final outfit. See `ASSET_BIBLE.md` and `PROJECT_STATUS.md`.

### 4A. Medic production candidate — 2026-12-21

The former unrigged blockout has been superseded and removed from the active project. A textured, skinned candidate derived from the owner-supplied Business Girl Blender source is now stored at `assets/characters/char_german_medic.glb`. It contains the source face/body, chestnut braid, hazel-green eyes, freckles, grey-green field clothing, helmet, boots, medical satchel and 12 animation clips. The working Blender file and detailed asset handoff are documented in `MEDIC_ASSET_HANDOFF.md` (included in the project documentation package when available).

The candidate is not approved canon. The medic's identity/name and final uniform specification remain open. The source asset's author and licence are unverified; do not ship or redistribute the model until those terms are confirmed. The model's GLB structure and animation data have been inspected, but a fresh visual test in the Godot editor remains outstanding.

A standalone animation review scene is available at `scenes/dev/medic_animation_viewer.tscn`. Open it in Godot and press F6 to inspect the imported model and select its clips. The existing narrative/relationship key `reyes` is retained for compatibility; `resources/characters/reyes.tres` now points its visual to `char_german_medic` through `visual_asset_id`.

## 5. Wider character cast

The cast extends beyond the German squad.

Important character categories:

### German military characters
Other soldiers, officers and personnel who may provide information, conflict, assistance or obstacles.

### Soviet soldiers
Recurring characters with their own duties, loyalties, histories and motivations. Some may become allies or friends depending on the player's actions and the story.

### Civilians and villagers
People with families, work, fears, relationships and reasons to distrust armed soldiers. They must have agency and boundaries.

### Special characters
Characters connected to major story events, mysteries, locations or optional storylines.

### Background NPCs
Reusable characters created from approved appearance, clothing and occupation templates. They must remain plausible for their location and role.

## 6. Romance and relationships

Romance is optional and character-specific.

Potential romantic interests are not limited to German squadmates. Soviet characters and civilians may also have romance paths where the narrative supports them.

The intended scale is approximately one to three meaningful romance interests in a given loop or storyline, not an expectation that the protagonist can romance every eligible character.

All romance-capable characters must be adults.

Romance must be earned through character-specific interactions and preserve consent, agency and believable boundaries.

Friendship, cooperation and trust are just as important as romance.

## 7. Loop memory and relationships

Only the protagonist normally remembers previous loops.

NPCs do not retain memories of previous loops. Their current-loop attitudes and relationship states reset with the world unless a specific authored permanent milestone says otherwise.

The protagonist's knowledge persists.

This allows him to:

- Remember names and personal histories.
- Recall family connections.
- Know a character's schedule.
- Remember previous conversations.
- Use information to unlock different dialogue.
- Avoid repeating discoveries.

Remembered information does not automatically persuade a character. The character still evaluates the protagonist's words and actions.

A character who perceives or remembers the loop would be a deliberate story exception and must be explicitly approved.

## 8. Relationship dimensions

Do not use one universal affection score.

Use only the dimensions relevant to a character:

- Trust.
- Respect.
- Cooperation.
- Fear.
- Resentment.
- Loyalty.
- Romantic interest.

Record which events change each dimension and whether the change resets or persists.

## 9. Historical and ethical framing

Characters should be written with historical care.

- Do not automatically portray German military characters as heroes.
- Do not portray Soviet characters as faceless enemies.
- Do not use civilians as rewards for helping them.
- Give characters conflicting motivations and individual perspectives.
- Treat occupation and civilian suffering seriously.
- Avoid propaganda stereotypes and simplistic national caricatures.

## 10. Visual identity standards

Named characters need stable and recognizable visual identities.

For each major character, create:

- Full-body front reference.
- Full-body side reference.
- Full-body back reference.
- Face close-up.
- Clothing and equipment details.
- Hair reference.
- Expression reference.
- Color and material notes.
- Body proportions and silhouette.
- Animation and rig requirements.

The visual direction is realistic, cinematic and grounded in 1943.

Do not use exaggerated anatomy or generic videogame styling.

A character's face, hairstyle, silhouette and identifying clothing details must remain consistent.

## 11. Character production process

Create and approve characters individually.

For each character:

1. Establish the character's narrative purpose.
2. Define their personality and background.
3. Establish relationships and motivations.
4. Explore visual concepts.
5. Approve their face and overall appearance.
6. Approve clothing and equipment.
7. Produce a complete reference sheet.
8. Record the approved design.
9. Only then proceed to production-ready 3D modeling and implementation.

Do not mass-produce characters before the visual direction is approved.

## 12. Character record template

### Identity
- Stable ID:
- Name:
- Age:
- Faction:
- Role:
- Location:
- Canon status:

### Narrative
- Short description:
- Background:
- Immediate goal:
- Long-term motivation:
- Fears:
- Values:
- Secrets:
- Contradictions:

### Relationships
- Relationship with protagonist:
- Important relationships:
- Initial attitude:
- Possible developments:
- Romance eligibility:
- Persistent milestones:

### Daily life
- Schedule:
- Important locations:
- Routine:
- Loop-specific events:

### Knowledge
- Facts the protagonist can discover:
- Facts the character knows:
- Knowledge-gated dialogue:
- Conditions for revealing secrets:

### Visual and audio
- Face reference:
- Body and silhouette:
- Hair:
- Clothing:
- Equipment:
- Voice:
- Animation requirements:

### Implementation
- Character ID:
- Character resource:
- Dialogue set:
- Schedule:
- Relationship profile:
- Spawn scene:
- Test cases:

## 13. Legacy character names

The following names appear in older prototype documentation:

- Elias.
- Harlan.
- Reyes.
- Vance.
- Marta.

These are legacy prototype references, not approved final characters.

They may be redesigned, renamed, repurposed or discarded. Do not assume their old biographies, appearance concepts or relationship configurations are canon.

## 14. Canon status definitions

**Established:** Explicitly approved or fixed by the current game design.

**Proposed:** An idea suggested for consideration, not yet approved.

**Open:** Intentionally undecided.

**Deprecated:** Old material retained only for historical reference.

Agents must not silently convert proposed or open material into established canon.
