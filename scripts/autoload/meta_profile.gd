extends Node
## ============================================================================
## META PROFILE — the "you" that survives the loop (autoload).
## ----------------------------------------------------------------------------
## DESIGN INTENT
## The time-loop contract is: the WORLD forgets, the PLAYER remembers.
## Everything in this autoload persists across loops (and across game restarts,
## saved to user://meta_profile.json). Three categories live here:
##
##   1. Meta-skills  — looting, quiet movement, first aid, marksmanship.
##                     They make a learning player measurably better but are
##                     NEVER required: every skill effect is a bonus on top of
##                     a baseline that already allows a perfect first run.
##   2. Meta flags   — pieces of intel/knowledge ("knows_farm_patrol").
##                     Used later to unlock shortcuts and dialogue options.
##   3. (future)     — unlocked scenes, endings seen, statistics.
##
## If you ever need "player-learned but world-visible" knowledge (e.g. the PC
## convinces someone they've met before), gate it behind a meta flag but keep
## the dialogue written so it also makes sense on a first loop.
## ============================================================================

const SAVE_PATH := "user://meta_profile.json"
const XP_PER_LEVEL := 100.0
const MAX_SKILL_LEVEL := 5

## Skill registry. Keep this declarative so UI/expansion can enumerate it.
const SKILLS := {
	"looting": "Scavenging — search containers faster",
	"quiet_movement": "Quiet movement — harder to spot/hear",
	"first_aid": "First aid — faster, better bandaging",
	"marksmanship": "Marksmanship — bonus rifle damage",
}

var skill_xp: Dictionary = {}      # skill_id -> float
var meta_flags: Dictionary = {}    # knowledge that survives loops

func _ready() -> void:
	_load_profile()


## ---------------------------------------------------------------------------
## Skills
## ---------------------------------------------------------------------------

## Adds XP. Levels are automatic: 100 XP per level, capped at MAX_SKILL_LEVEL.
func add_skill_xp(skill_id: String, amount: float) -> void:
	if not SKILLS.has(skill_id):
		push_warning("MetaProfile: unknown skill '%s'" % skill_id)
		return
	var before := skill_level(skill_id)
	skill_xp[skill_id] = float(skill_xp.get(skill_id, 0.0)) + amount
	if skill_level(skill_id) > before:
		Events.toast.emit("You're getting better at this — %s now %d/5." % [
			SKILLS[skill_id], skill_level(skill_id)])


func skill_level(skill_id: String) -> int:
	var lvl := 1 + int(float(skill_xp.get(skill_id, 0.0)) / XP_PER_LEVEL)
	return clampi(lvl, 1, MAX_SKILL_LEVEL)


func skill_progress(skill_id: String) -> float:
	## 0..1 progress toward the next level (for a future skills panel).
	return fmod(float(skill_xp.get(skill_id, 0.0)), XP_PER_LEVEL) / XP_PER_LEVEL


## ---------------------------------------------------------------------------
## Skill effects — the ONLY place balance multipliers live.
## Baselines are designed so a fresh profile (all level 1) can finish Day 1.
## ---------------------------------------------------------------------------

func loot_time_multiplier() -> float:
	## Search time multiplier: 1.0 -> 0.52 across the levels.
	return 1.0 - 0.12 * float(skill_level("looting") - 1)


func detection_multiplier() -> float:
	## Multiplies enemy vision range against the player: 1.0 -> ~0.60.
	return pow(0.88, float(skill_level("quiet_movement") - 1))


func first_aid_bonus() -> float:
	## Fractional speed-up of bandage channels: 0.0 -> 1.0 (2x faster).
	return 0.25 * float(skill_level("first_aid") - 1)


func damage_bonus() -> float:
	## Flat bonus rifle damage: 0 -> +12 (3 dmg per level).
	return 3.0 * float(skill_level("marksmanship") - 1)


## ---------------------------------------------------------------------------
## Meta flags (persistent knowledge)
## ---------------------------------------------------------------------------

func set_meta_flag(flag: String, value: bool = true) -> void:
	meta_flags[flag] = value
	save_profile()  # small file; cheap and keeps saves always-current


func has_meta_flag(flag: String) -> bool:
	return meta_flags.get(flag, false)


## ---------------------------------------------------------------------------
## Persistence
## ---------------------------------------------------------------------------

func save_profile() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("MetaProfile: could not write save file.")
		return
	f.store_string(JSON.stringify({
		"skill_xp": skill_xp,
		"meta_flags": meta_flags,
	}, "\t"))
	f.close()


func _load_profile() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	skill_xp = parsed.get("skill_xp", {})
	meta_flags = parsed.get("meta_flags", {})


## Debug/testing helper: forget everything (e.g. bound to a debug key later).
func wipe() -> void:
	skill_xp.clear()
	meta_flags.clear()
	save_profile()
	Events.toast.emit("Meta profile wiped.")
