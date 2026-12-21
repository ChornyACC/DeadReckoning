extends Node
## ============================================================================
## TIME MANAGER — the clock of the CURRENT day (autoload, volatile).
## ----------------------------------------------------------------------------
## DESIGN INTENT
## Day 1 runs from 05:00 (dawn) to 24:00 (end of day) in continuous time.
## The "lenient timer" of the loop rules is simply: the day always ends, and
## ending the day ALWAYS forces a loop. No death required — you just run out
## of daylight. This makes the day a resource: scouting loops, speedrun loops,
## "safe" loops all spend it differently.
##
## Continuous time (not discrete blocks) was chosen because it feeds three
## systems at once without polling weirdness:
##   - the sun/lighting (main.gd animates the DirectionalLight),
##   - enemy perception (vision range shrinks at night),
##   - intimacy windows (night + camp = the quiet-hours window).
##
## EXPANSION (Days 2-7): keep this exactly as-is and let LoopManager decide
## WHICH day config to load (day number, start hour, weather, spawn tables).
## A full week is just `day` moving forward instead of always resetting to 1.
## ============================================================================

## Real seconds for one full in-game day (05:00 -> 24:00). 900 = ~15 minutes:
## long enough to do everything, short enough that a failed loop doesn't hurt.
const DAY_LENGTH_REAL_SECONDS := 900.0
const START_HOUR := 5.0
const END_HOUR := 24.0

enum TimeBlock { DAWN, MORNING, MIDDAY, AFTERNOON, DUSK, NIGHT }

var day: int = 1            # which day we are on (always 1 until Days 2-7 exist)
var hour: float = START_HOUR
var running: bool = true    # false after day_ended, until the next loop

var _day_ended_emitted := false
var _current_block := -1

func _process(delta: float) -> void:
	if not running:
		return
	## Continuous time: map real seconds onto the 5:00->24:00 span.
	hour += delta * (END_HOUR - START_HOUR) / DAY_LENGTH_REAL_SECONDS

	var b := get_block(hour)
	if b != _current_block:
		_current_block = b
		Events.time_block_changed.emit(b)
	Events.hour_changed.emit(hour)

	if hour >= END_HOUR and not _day_ended_emitted:
		_day_ended_emitted = true
		running = false
		Events.day_ended.emit()


## ---------------------------------------------------------------------------
## Queries
## ---------------------------------------------------------------------------

func get_block(h: float) -> int:
	if h < 7.0:
		return TimeBlock.DAWN
	elif h < 11.0:
		return TimeBlock.MORNING
	elif h < 14.0:
		return TimeBlock.MIDDAY
	elif h < 18.0:
		return TimeBlock.AFTERNOON
	elif h < 20.0:
		return TimeBlock.DUSK
	return TimeBlock.NIGHT


func block_name(block: int) -> String:
	match block:
		TimeBlock.DAWN: return "Dawn"
		TimeBlock.MORNING: return "Morning"
		TimeBlock.MIDDAY: return "Midday"
		TimeBlock.AFTERNOON: return "Afternoon"
		TimeBlock.DUSK: return "Dusk"
		TimeBlock.NIGHT: return "Night"
	return "?"


func is_night() -> bool:
	return get_block(hour) == TimeBlock.NIGHT


func is_dark() -> bool:
	## Used by enemy vision. Dusk counts as "getting dark" (half light).
	return is_night() or get_block(hour) == TimeBlock.DUSK


func clock_string() -> String:
	var h := int(hour)
	var m := int(fmod(hour, 1.0) * 60.0)
	return "%02d:%02d" % [h, m]


## ---------------------------------------------------------------------------
## Loop integration
## ---------------------------------------------------------------------------

## Called by LoopManager when the world resets. Day 1 prototype: always back
## to the very beginning of Day 1.
func reset_day() -> void:
	day = 1
	hour = START_HOUR
	_day_ended_emitted = false
	running = true
	_current_block = get_block(hour)
	Events.time_block_changed.emit(_current_block)
