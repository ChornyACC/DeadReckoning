class_name RoadPatrol
extends Node3D
## PLACEHOLDER patrol. Its position is a pure function of the world clock, so it follows the
## same route at the same time every loop: that is the knowledge the player can learn.
## Being spotted at close range ends the loop through the normal reset path.

const START_HOUR := 6.5
const START_Z := -60.0
const END_Z := 60.0
const SPEED := 1.5
const SPOT_RANGE_STANDING := 10.0
const SPOT_RANGE_CROUCHING := 6.0
const SEEN_FROM_AFAR_RANGE := 30.0
const DEATH_DELAY := 1.2

var player: Player
var _death_timer: float = -1.0

func _ready() -> void:
	for x in [-1.2, 0.0, 1.2]:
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
	return _distance_travelled() >= 0.0 and global_position.z <= END_Z

func _distance_travelled() -> float:
	var real_seconds: float = (TimeManager.hour - START_HOUR) * TimeManager.DAY_REAL_SECONDS / (TimeManager.DAY_END - TimeManager.DAY_START)
	return real_seconds * SPEED

func _update_position() -> void:
	global_position = Vector3(0.0, 0.0, START_Z + maxf(_distance_travelled(), 0.0))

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
	var spot_range: float = SPOT_RANGE_CROUCHING if player.crouching else SPOT_RANGE_STANDING
	if distance <= spot_range and not GameState.god_mode:
		Events.notify.emit("You were spotted.")
		MetaProfile.learn("road_patrol_0630")
		_death_timer = DEATH_DELAY
	elif distance <= SEEN_FROM_AFAR_RANGE:
		MetaProfile.learn("road_patrol_0630")
