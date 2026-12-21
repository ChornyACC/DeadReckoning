extends Node
## ============================================================================
## GAME STATE — volatile per-loop world state (autoload).
## ----------------------------------------------------------------------------
## Anything that the RESET must wipe lives here: inventory, one-loop flags,
## objective progress. LoopManager.reset() wipes it; nothing else should.
##
## Things that survive loops belong in MetaProfile (skills/intel) or in
## RelationshipManager's persistent knowledge.
##
## Objectives are kept here too (they're per-loop progress), with their
## *definitions* static so the HUD can render them any time.
## ============================================================================

var ammo_reserve: int = 0
var medkits: int = 0
var rations: int = 0
var crates_looted: int = 0

## One-loop world flags ("camp_established", "marta_gave_food", ...).
var flags: Dictionary = {}

## Objective id -> { "text": String, "done": bool }
var objectives: Dictionary = {}

func _ready() -> void:
	_define_objectives()
	reset()


## ---------------------------------------------------------------------------
## Objectives — the "what am I supposed to do" layer. A first-time player can
## finish Day 1 using ONLY this list plus what NPCs tell them.
## ---------------------------------------------------------------------------

func _define_objectives() -> void:
	objectives = {
		"find_harlan": {"text": "Find Sgt. Hale", "done": false},
		"find_elias": {"text": "Find Pvt. Ellis", "done": false},
		"find_reyes": {"text": "Find Medic Reyes", "done": false},
		"find_vance": {"text": "Find Cpl. Vance", "done": false},
		"scavenge": {"text": "Scavenge supplies (search 3 crates)", "done": false},
		"camp": {"text": "Establish a hidden camp before dark", "done": false},
		"night": {"text": "Make it to nightfall", "done": false},
	}


## ---------------------------------------------------------------------------
## Reset (called by LoopManager every loop)
## ---------------------------------------------------------------------------

func reset() -> void:
	ammo_reserve = 40
	medkits = 1
	rations = 2
	crates_looted = 0
	flags.clear()
	for id in objectives:
		objectives[id]["done"] = false


## ---------------------------------------------------------------------------
## Flags
## ---------------------------------------------------------------------------

func set_flag(flag: String, value: bool = true) -> void:
	flags[flag] = value


func has_flag(flag: String) -> bool:
	return flags.get(flag, false)


## ---------------------------------------------------------------------------
## Objectives API
## ---------------------------------------------------------------------------

func complete_objective(id: String) -> void:
	if not objectives.has(id) or objectives[id]["done"]:
		return
	objectives[id]["done"] = true
	Events.toast.emit("OBJECTIVE COMPLETE — %s" % objectives[id]["text"])
	Events.objective_completed.emit(id)


func is_objective_done(id: String) -> bool:
	return objectives[id]["done"] if objectives.has(id) else false


func objectives_text() -> Array[String]:
	var out: Array[String] = []
	for id in objectives:
		var mark := "[x] " if objectives[id]["done"] else "[ ] "
		out.append(mark + objectives[id]["text"])
	return out


## ---------------------------------------------------------------------------
## Inventory (each mutator notifies the HUD through Events)
## ---------------------------------------------------------------------------

func add_ammo(n: int) -> void:
	ammo_reserve += n
	Events.player_supplies_changed.emit()


func use_ammo(n: int) -> bool:
	if ammo_reserve < n:
		return false
	ammo_reserve -= n
	Events.player_supplies_changed.emit()
	return true


func add_medkit(n: int = 1) -> void:
	medkits += n
	Events.player_supplies_changed.emit()


func use_medkit() -> bool:
	if medkits <= 0:
		return false
	medkits -= 1
	Events.player_supplies_changed.emit()
	return true


func add_rations(n: int = 1) -> void:
	rations += n
	Events.player_supplies_changed.emit()


func use_ration() -> bool:
	if rations <= 0:
		return false
	rations -= 1
	Events.player_supplies_changed.emit()
	return true
