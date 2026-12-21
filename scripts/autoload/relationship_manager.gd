extends Node
## ============================================================================
## RELATIONSHIP MANAGER — the relationship & intimacy framework (autoload).
## ----------------------------------------------------------------------------
## ARCHITECTURE
##   CharacterData (.tres)     static identity + intimacy gate config
##   RelationshipState (here)  runtime trust/fear/flags for the CURRENT loop
##   MetaProfile               knowledge about the person that persists loops
##
## TRUST ECONOMY (Day 1 tuning — keep first-try completable):
##   baseline            35
##   first contact      +10   (talking to them after finding them)
##   fought beside      +10   (they fired at enemies near you)
##   bandaged by you    +18
##   shared_fire        +6    (sat at the established campfire)
##   shared_food        +6    (camp established while you still had rations)
##   intimate scene     +10   (aftermath)
##   -> max ~79 with a full-day "good" run. Gates sit at 55/65 so a perfect
##      first run reaches exactly ONE partner comfortably, a skilled one two.
##
## SHORT-TERM vs PERSISTENT MEMORY
##   reset_short_term() runs every loop: trust/fear snap back to baseline and
##   transient flags clear. Flags whose names start with "knows_" are written
##   to MetaProfile — that is knowledge the PLAYER carries, not the NPC.
## ============================================================================

const CHARACTER_IDS := ["harlan", "elias", "reyes", "vance", "marta"]

var _data: Dictionary = {}     # id -> CharacterData
var _states: Dictionary = {}   # id -> RelationshipState


class RelationshipState:
	extends RefCounted
	var trust: float = 35.0
	var fear: float = 10.0
	var attraction: float = 5.0
	var mood: String = "guarded"   # TODO: drive mood from events per character
	var flags: Dictionary = {}     # this-loop relational flags


func _ready() -> void:
	for id in CHARACTER_IDS:
		_data[id] = load("res://resources/characters/%s.tres" % id)
		_states[id] = _fresh_state(_data[id])


func _fresh_state(data: CharacterData) -> RelationshipState:
	var s := RelationshipState.new()
	s.trust = data.baseline_trust
	s.fear = data.baseline_fear
	s.attraction = data.baseline_attraction
	return s


## ---------------------------------------------------------------------------
## Queries
## ---------------------------------------------------------------------------

func get_data(id: String) -> CharacterData:
	return _data.get(id)


func get_state(id: String) -> RelationshipState:
	return _states.get(id)


func get_trust(id: String) -> float:
	return get_state(id).trust if _states.has(id) else 0.0


func has_flag(id: String, flag: String) -> bool:
	var s := get_state(id)
	return s.flags.get(flag, false) if s else false


func set_flag(id: String, flag: String, value: bool = true) -> void:
	var s := get_state(id)
	if s == null:
		return
	s.flags[flag] = value
	## Persistent knowledge: what the PLAYER learns carries across loops.
	if flag.begins_with("knows_"):
		MetaProfile.set_meta_flag(flag, value)
	Events.relationship_changed.emit(id)


## ---------------------------------------------------------------------------
## Trust adjustments
## ---------------------------------------------------------------------------

func adjust(id: String, trust_delta: float, reason: String = "") -> void:
	var s := get_state(id)
	if s == null:
		return
	s.trust = clampf(s.trust + trust_delta, 0.0, 100.0)
	Events.relationship_changed.emit(id)
	if reason != "":
		Events.toast.emit(reason)


## ---------------------------------------------------------------------------
## INTIMACY WINDOW — the gate system
## ----------------------------------------------------------------------------
## A window opens only when ALL of the following hold:
##   * night time (TimeManager),
##   * a camp is established (safety),
##   * trust >= the character's threshold,
##   * every flag in CharacterData.required_flags is set this loop,
##   * the character is present and healthy (caller checks node state).
## Each failure returns a HUMAN-readable reason so the game can tell the
## player what's missing without ever feeling like a stat sheet.
## ---------------------------------------------------------------------------

func check_intimacy_window(id: String) -> Dictionary:
	var data := get_data(id)
	var s := get_state(id)
	if data == null or s == null:
		return {"allowed": false, "reason": "Nobody like that here."}

	if not GameState.has_flag("camp_established"):
		return {"allowed": false, "reason": "Not out here. You'd need somewhere safe first."}
	if not TimeManager.is_night():
		return {"allowed": false, "reason": "Not with the light still up. It would have to be dark and quiet."}
	if s.trust < data.trust_for_intimacy:
		return {"allowed": false, "reason": "%s doesn't trust you that much yet." % data.display_name}
	for flag in data.required_flags:
		if not s.flags.get(flag, false):
			return {"allowed": false, "reason": "%s isn't ready for that. Something is missing between you." % data.display_name}
	return {"allowed": true, "reason": ""}


## Candidates whose window is open right now (caller pre-filters alive/present).
func get_intimacy_candidates(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		if check_intimacy_window(id)["allowed"]:
			out.append(id)
	return out


## ---------------------------------------------------------------------------
## Intimate scenes — GATED PLACEHOLDERS
## ----------------------------------------------------------------------------
## The full gating framework is live. The SCENES themselves are TODO content.
## When real scenes are written, each character gets their own scene/sequence
## and start_intimate_scene() dispatches to it by id.
## ---------------------------------------------------------------------------

func start_intimate_scene(id: String) -> void:
	var check := check_intimacy_window(id)
	if not check["allowed"]:
		# The campfire dialogue pre-filters, but this stays safe for other
		# future entry points (rain shelter, captured enemies, etc.).
		Events.toast.emit(check["reason"])
		return

	# Hand the beat to the HUD, which opens the (currently placeholder)
	# fullscreen scene panel and pauses the tree until "Continue".
	Events.intimate_scene_started.emit(id)
	_run_intimate_scene_placeholder(id)


## TODO(adult-content): implement the actual scene content per character.
## Intended structure once written:
##   1. A short vulnerable dialogue beat (character-specific, written per arc).
##   2. Consent check — the design REQUIRES mutually-wanted paths to be the
##      high-quality outcomes; pressured/coercive paths exist but must resolve
##      to clearly worse relationship/ending outcomes.
##   3. The scene itself (own scene file per character, e.g.
##      scenes/intimate/harlan_night1.tscn) — placeholder for now.
##   4. Aftermath: complete_intimate_scene() applies trust + flags + memories.
func _run_intimate_scene_placeholder(_id: String) -> void:
	pass  # Placeholder on purpose — see TODO block above.


## Called by the HUD when the player closes the placeholder panel.
func complete_intimate_scene(id: String) -> void:
	var s := get_state(id)
	if s == null:
		return
	s.trust = clampf(s.trust + 10.0, 0.0, 100.0)
	s.flags["intimacy_day1"] = true
	s.fear = maxf(s.fear - 5.0, 0.0)
	Events.intimate_scene_finished.emit(id)
	Events.relationship_changed.emit(id)
	Events.toast.emit("Something changed between you. It won't un-happen.")


## ---------------------------------------------------------------------------
## Loop reset — the world forgets, the player does not
## ---------------------------------------------------------------------------

func reset_short_term() -> void:
	for id in _states:
		var data := get_data(id)
		var s := get_state(id)
		s.trust = data.baseline_trust
		s.fear = data.baseline_fear
		s.attraction = data.baseline_attraction
		s.mood = "guarded"
		s.flags.clear()
	Events.toast.emit("Dawn again. Nobody remembers last night but you.")
