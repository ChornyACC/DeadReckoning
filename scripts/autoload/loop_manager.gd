extends Node
## ============================================================================
## LOOP MANAGER — the heart of the game (autoload).
## ----------------------------------------------------------------------------
## LOOP RULES (from the design doc):
##   1. Death            -> instant reset to the start of Day 1.
##   2. Manual reset     -> always available (K key + pause menu button).
##   3. End-of-day timer -> lenient; when the day ends, a loop happens anyway.
##
## The game must be completable on the first try. Loops are a LEARNING tool:
## the world forgets (GameState, Relationships short-term, TimeManager), but
## the player keeps everything in MetaProfile.
##
## RESET STRATEGY
## We rebuild the world by reloading the main scene. Autoloads survive the
## reload, so each one resets its own state first; the scene tree (player,
## squad, enemies, world, HUD) is constructed fresh from scripts. This keeps
## "what resets" explicit and makes expanding to Days 2-7 a matter of choosing
## a different day config here.
## ============================================================================

## How long the death/day-end beat lasts before the reload. Kept short so the
## reset FEELS instant; the HUD shows a fade + cause line during this window.
const DEATH_RESET_DELAY := 0.9
const DAY_END_RESET_DELAY := 1.4

var loop_count: int = 0            # number of completed resets (display = +1)
var last_loop_cause: String = ""   # shown on HUD/debug

var _loop_pending := false


func _ready() -> void:
	## LoopManager must keep working while the tree is paused (pause menu).
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.player_died.connect(_on_player_died)
	Events.day_ended.connect(_on_day_ended)


func _unhandled_input(event: InputEvent) -> void:
	## Manual reset is ALWAYS available — one of the three loop triggers.
	if event.is_action_pressed("loop_reset"):
		manual_reset()


## ---------------------------------------------------------------------------
## Loop triggers
## ---------------------------------------------------------------------------

func _on_player_died(cause: String) -> void:
	_begin_loop("K.I.A. — %s" % cause, DEATH_RESET_DELAY)


func _on_day_ended() -> void:
	_begin_loop("Night fell. The day is over.", DAY_END_RESET_DELAY)


func manual_reset() -> void:
	_begin_loop("Manual reset.", 0.0)


## ---------------------------------------------------------------------------
## The reset itself
## ---------------------------------------------------------------------------

func _begin_loop(cause: String, delay: float) -> void:
	if _loop_pending:
		return  # a death + day end in the same frame must not double-fire
	_loop_pending = true
	last_loop_cause = cause

	# Give the HUD time to show the fade/cause beat.
	Events.loop_reset_beginning.emit(cause)
	await get_tree().create_timer(delay, true).timeout

	_start_loop()

	# Scene reload destroys the old tree; clear the guard after one frame so
	# the next loop trigger works.
	await get_tree().process_frame
	_loop_pending = false


func _start_loop() -> void:
	loop_count += 1

	# 1) Persist the player's meta progress FIRST — this is the whole point.
	MetaProfile.save_profile()

	# 2) Wipe everything the world is allowed to forget.
	GameState.reset()
	Relationships.reset_short_term()
	TimeManager.reset_day()

	# 3) Rebuild the world.
	get_tree().paused = false
	get_tree().reload_current_scene()

	Events.loop_started.emit(loop_count)


## Display helper: humans count from 1, and the first run is "Loop 1".
func display_loop_number() -> int:
	return loop_count + 1
