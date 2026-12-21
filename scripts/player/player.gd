class_name Player
extends CharacterBody3D
## Minimal first-person controller with an interaction ray.

const WALK_SPEED := 4.5
const SPRINT_SPEED := 7.0
const CROUCH_SPEED := 2.2
const JUMP_VELOCITY := 4.5
const MOUSE_SENSITIVITY := 0.002
const STAND_HEIGHT := 1.6
const CROUCH_HEIGHT := 1.0
const REACH := 2.5

var crouching: bool = false
var _camera: Camera3D
var _ray: RayCast3D
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _last_prompt: String = ""

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)

	_camera = Camera3D.new()
	_camera.position.y = STAND_HEIGHT
	add_child(_camera)

	_ray = RayCast3D.new()
	_ray.target_position = Vector3(0.0, 0.0, -REACH)
	_ray.add_exception(self)
	_camera.add_child(_ray)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		rotate_y(-motion.relative.x * MOUSE_SENSITIVITY)
		_camera.rotation.x = clampf(_camera.rotation.x - motion.relative.y * MOUSE_SENSITIVITY, -1.5, 1.5)
	elif event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interact"):
		var target := _ray.get_collider() as Interactable
		if target != null:
			target.interact(self)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	crouching = Input.is_action_pressed("crouch")
	var speed: float = WALK_SPEED
	if crouching:
		speed = CROUCH_SPEED
	elif Input.is_action_pressed("sprint"):
		speed = SPRINT_SPEED
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	move_and_slide()

	var target_height: float = CROUCH_HEIGHT if crouching else STAND_HEIGHT
	_camera.position.y = move_toward(_camera.position.y, target_height, 6.0 * delta)
	_update_prompt()

func _update_prompt() -> void:
	var target := _ray.get_collider() as Interactable
	var prompt: String = target.get_prompt() if target != null else ""
	if prompt != _last_prompt:
		_last_prompt = prompt
		Events.prompt_changed.emit(prompt)
