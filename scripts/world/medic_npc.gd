class_name MedicNpc
extends Interactable
## PLACEHOLDER dialogue for the squad medic. "Lena Hoffmann" is a Proposed working name
## (CHARACTER_BIBLE.md); identity, voice and lines are not approved canon.
## She never remembers earlier loops. Only the player's knowledge changes what she says.

const FOLLOW_DISTANCE := 2.5
const WALK_SPEED := 1.6
const RUN_SPEED := 4.0
const RUN_DISTANCE := 7.0

var _animations: AnimationPlayer
var _current_clip: String = ""

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	_animations = CharacterVisual.attach(self, CharacterVisual.MEDIC_MODEL)
	_play("Idle_Breathing")

func _play(prefix: String) -> void:
	if prefix == _current_clip:
		return
	_current_clip = prefix
	CharacterVisual.play_looping(_animations, prefix)

func _physics_process(delta: float) -> void:
	if not GameState.has_flag("lena_following"):
		return
	var player := get_tree().current_scene.get_node_or_null("Player") as Node3D
	if player == null:
		return
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	var distance: float = offset.length()
	if distance > FOLLOW_DISTANCE:
		var direction: Vector3 = offset / distance
		var running: bool = distance > RUN_DISTANCE
		global_position += direction * (RUN_SPEED if running else WALK_SPEED) * delta
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 8.0 * delta)
		_play("Run" if running else "Walk")
	else:
		_play("Idle_Breathing")

func get_prompt() -> String:
	return "[E] Talk to the medic"

func interact(_player: Node) -> void:
	GameState.set_flag("lena_following")
	var first_contact: bool = MetaProfile.learn("lena_hoffmann")
	if first_contact:
		Events.notify.emit("Lena: \"Hoffmann. Medic. The truck is finished - we need to be off this road before something comes along it. I'll stay with you.\"")
	elif MetaProfile.knows("route_schedule") and not GameState.has_flag("lena_heard_schedule"):
		GameState.set_flag("lena_heard_schedule")
		Events.notify.emit("Lena: \"A schedule with our convoy on it, circled in advance? Then they did not stumble onto us. Someone told them. Say nothing to the others yet.\"")
	elif MetaProfile.knows("road_patrol_0630") and not GameState.has_flag("lena_listened"):
		GameState.set_flag("lena_listened")
		Events.notify.emit("Lena: \"A patrol at half past six? ... How could you know that? Fine. We'll keep to the trees, well clear of the road.\"")
	elif GameState.has_flag("lena_listened"):
		Events.notify.emit("Lena: \"Keep away from the road. I'll follow you.\"")
	else:
		Events.notify.emit("Lena: \"Stay close. Keep your head down.\"")
