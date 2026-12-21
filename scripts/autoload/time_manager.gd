extends Node
## Authoritative in-world clock. The day runs 05:00 -> 24:00, then emits day_ended once.

signal day_ended

const DAY_START := 5.0
const DAY_END := 24.0
const DAY_REAL_SECONDS := 900.0

var hour: float = DAY_START
var time_scale: float = 1.0
var _ended: bool = false

func _process(delta: float) -> void:
	if _ended:
		return
	hour += delta * time_scale * (DAY_END - DAY_START) / DAY_REAL_SECONDS
	if hour >= DAY_END:
		hour = DAY_END
		_ended = true
		day_ended.emit()

func reset_day() -> void:
	hour = DAY_START
	_ended = false

func set_hour(value: float) -> void:
	hour = clampf(value, DAY_START, DAY_END)

func clock_string() -> String:
	var h: int = int(hour)
	var m: int = int((hour - h) * 60.0)
	return "%02d:%02d" % [h % 24, m]
