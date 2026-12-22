class_name RoadPatrol
extends Node3D
## PLACEHOLDER patrol. Its position is a pure function of the world clock, so it follows the
## same route at the same time every loop: that is the knowledge the player can learn.
## Being spotted at close range ends the loop through the normal reset path.

const DEATH_DELAY := 1.2

var schedule_id: String = "road_patrol"
var player: Player
var _death_timer: float = -1.0
var _schedule: Dictionary

func _ready() -> void:
	_schedule = ScheduleCatalog.get_entry(schedule_id)
	assert(not _schedule.is_empty(), "Unknown schedule: %s" % schedule_id)
	for x: float in _schedule["offsets_x"]:
		var body := MeshInstance3D.new()
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.35
		capsule.height = 1.75
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.75, 0.2, 0.2)
		capsule.material = mat
		body.mesh = capsule
		body.position = Vector3(x, 0.9, 0.0)
		add_child(body)
	_update_position()

func is_active() -> bool:
	return _distance_travelled() >= 0.0 and global_position.z <= float(_schedule["end_z"])

func _distance_travelled() -> float:
	var real_seconds: float = (TimeManager.hour - float(_schedule["start_hour"])) * TimeManager.DAY_REAL_SECONDS / (TimeManager.DAY_END - TimeManager.DAY_START)
	return real_seconds * float(_schedule["speed"])

func _update_position() -> void:
	global_position = Vector3(float(_schedule["x"]), 0.0, float(_schedule["start_z"]) + maxf(_distance_travelled(), 0.0))

func _process(delta: float) -> void:
	_update_position()
	visible = is_active()
	if _death_timer >= 0.0:
		_death_timer -= delta
		if _death_timer < 0.0:
			LoopManager.request_reset("death")
		return
	if not visible or player == null or LoopManager.is_resetting():
		return
	var offset: Vector3 = player.global_position - global_position
	var distance: float = Vector2(offset.x, offset.z).length()
	var spot_range: float = float(_schedule["spot_range_crouching"]) if player.crouching else float(_schedule["spot_range_standing"])
	if distance <= spot_range and not GameState.god_mode:
		Events.notify.emit("You were spotted.")
		MetaProfile.learn(String(_schedule["knowledge"]))
		_death_timer = DEATH_DELAY
	elif distance <= float(_schedule["seen_from_afar_range"]):
		MetaProfile.learn(String(_schedule["knowledge"]))
