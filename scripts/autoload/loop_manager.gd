extends Node
## Owns loop reset orchestration. Death, day end and manual reset share one lifecycle.

var _resetting: bool = false

func _ready() -> void:
	TimeManager.day_ended.connect(request_reset.bind("day_end"))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("loop_reset"):
		request_reset("manual")
	elif event.is_action_pressed("wipe_profile"):
		MetaProfile.wipe()
		request_reset("wipe")

func is_resetting() -> bool:
	return _resetting

func request_reset(reason: String) -> void:
	if _resetting:
		return
	_resetting = true
	Events.loop_ending.emit(reason)
	GameState.reset()
	TimeManager.reset_day()
	get_tree().paused = false
	get_tree().reload_current_scene()
	await get_tree().process_frame
	MetaProfile.loop_index += 1
	MetaProfile.save()
	_resetting = false
	Events.loop_started.emit(MetaProfile.loop_index)
