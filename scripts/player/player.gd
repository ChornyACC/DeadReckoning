class_name Player
extends CharacterBody3D
## ============================================================================
## PLAYER — pure first-person controller (no body/arms yet, camera-only).
## ----------------------------------------------------------------------------
## All nodes are built in code (greybox prototype convention): collision,
## head pivot, camera. Movement/aiming is intentionally plain so combat never
## overshadows the loop + relationship systems.
##
## Loop integration: on death this node only reports + disables itself;
## LoopManager owns the actual reset. The player must never call reload code.
##
## Stealth hooks used by enemies:
##   * crouching shrinks the enemy vision range against you (0.6x)
##   * MetaProfile "quiet_movement" skill multiplies that further
## ============================================================================

const WALK_SPEED := 4.3
const SPRINT_SPEED := 7.0
const CROUCH_SPEED := 2.2
const ACCELERATION := 12.0
const GRAVITY := 14.0
const JUMP_VELOCITY := 4.5
const MOUSE_SENSITIVITY := 0.0022
const STAND_EYE_HEIGHT := 1.62
const CROUCH_EYE_HEIGHT := 1.05

const MAG_SIZE := 8                      # semi-auto rifle,Garand-flavored
const FIRE_COOLDOWN := 0.35
const RELOAD_TIME := 2.4
const BASE_DAMAGE := 34.0
const MAX_HEALTH := 100.0
## Gentle mercy regen up to a cap; medkits (F) heal fully. Skilled play can
## still ignore regen by not getting hit.
const REGEN_DELAY := 6.0
const REGEN_RATE := 3.0
const REGEN_CAP := 60.0

const INTERACT_RANGE := 2.8
## Interaction ray hits: world | enemies (blockers) | squad | interactables.
const INTERACT_MASK := 1 | 4 | 8 | 16
## Bullet ray hits: world | enemies (squad excluded: no friendly fire).
const SHOOT_MASK := 1 | 4

var health := MAX_HEALTH
var mag_ammo := MAG_SIZE
var is_dead := false
var is_crouching := false
## CHEAT: ignore all incoming damage (toggled from the cheat console).
var god_mode := false

var _head: Node3D
var _camera: Camera3D
var _fire_cooldown_left := 0.0
var _reloading := false
var _time_since_damage := 99.0
var _shot_queued := false        # LMB in _input; raycast runs in physics step
var _hud: Node = null            # cached HUD reference (mouse ownership)

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2      # player layer
	collision_mask = 1       # collide with world only (walk through allies)
	_build_body()
	_set_mouse_captured(true)

	# Reserve changes (loot) also refresh the HUD's ammo readout.
	Events.player_supplies_changed.connect(func(): _emit_ammo())
	_emit_ammo()
	Events.player_health_changed.emit(health, MAX_HEALTH)


func _build_body() -> void:
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	col.shape = capsule
	add_child(col)

	_head = Node3D.new()
	_head.name = "Head"
	_head.position.y = STAND_EYE_HEIGHT
	add_child(_head)

	_camera = Camera3D.new()
	_camera.fov = 80.0
	_camera.near = 0.05
	_head.add_child(_camera)
	_camera.current = true


## ---------------------------------------------------------------------------
## Input / look
## ---------------------------------------------------------------------------

## ---------------------------------------------------------------------------
## Input / look
## ----------------------------------------------------------------------------
## We read mouse input in `_input` (not `_unhandled_input`) so raw mouse
## motion can never be swallowed by a GUI Control sitting under the cursor.
## Everything is guarded by `_ui_open()` so the camera never fights the HUD
## for the cursor, and `_process` re-captures the mouse whenever gameplay is
## active and the cursor is somehow free (boot timing, alt-tab, stray state).
## ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if is_dead or _ui_open():
		return
	if event is InputEventMouseMotion and _mouse_captured():
		rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
		_head.rotation.x = clampf(
			_head.rotation.x - event.relative.y * MOUSE_SENSITIVITY,
			-1.5, 1.5)
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT and _mouse_captured():
		# Queue, don't fire: physics space queries are only reliable inside
		# _physics_process. This was the bug that made clicks miss enemies.
		_shot_queued = true


func _process(_delta: float) -> void:
	## Mouse recapture heal: the HUD is the single owner of the cursor while
	## a panel is open; the player owns it during gameplay and reclaims it
	## here whenever it's free for any reason.
	if is_dead or _ui_open():
		return
	if not _mouse_captured():
		_set_mouse_captured(true)


## True while any HUD panel owns the mouse (pause menu, dialogue, intimate
## scene placeholder). The HUD registers itself in the "hud" group.
func _ui_open() -> bool:
	if _hud == null or not is_instance_valid(_hud):
		_hud = get_tree().get_first_node_in_group("hud")
	return _hud != null and _hud.is_ui_open()


func _mouse_captured() -> bool:
	return Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED


func _set_mouse_captured(captured: bool) -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if captured else Input.MOUSE_MODE_VISIBLE)


## ---------------------------------------------------------------------------
## Physics / movement
## ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_fire_cooldown_left = maxf(_fire_cooldown_left - delta, 0.0)
	_handle_crouch(delta)
	_handle_movement(delta)
	_handle_regen(delta)
	_handle_actions()
	_handle_interaction()
	if _shot_queued:
		_shot_queued = false
		_try_shoot()


func _handle_crouch(delta: float) -> void:
	## Crouch: camera height + speed + stealth multiplier. Capsule stays full
	## height for simplicity (TODO: shrink capsule when animations exist).
	is_crouching = Input.is_action_pressed("crouch")
	var target := CROUCH_EYE_HEIGHT if is_crouching else STAND_EYE_HEIGHT
	_head.position.y = lerpf(_head.position.y, target, delta * 10.0)


func _handle_movement(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var speed := WALK_SPEED
	if is_crouching:
		speed = CROUCH_SPEED
	elif Input.is_action_pressed("sprint") and input_dir != Vector2.ZERO:
		speed = SPRINT_SPEED

	var target_v := direction * speed
	velocity.x = lerpf(velocity.x, target_v.x, delta * ACCELERATION)
	velocity.z = lerpf(velocity.z, target_v.z, delta * ACCELERATION)
	move_and_slide()


func _handle_regen(delta: float) -> void:
	_time_since_damage += delta
	if _time_since_damage > REGEN_DELAY and health < REGEN_CAP and health > 0.0:
		health = minf(health + REGEN_RATE * delta, REGEN_CAP)
		Events.player_health_changed.emit(health, MAX_HEALTH)


func _handle_actions() -> void:
	if Input.is_action_just_pressed("reload"):
		_reload()
	if Input.is_action_just_pressed("use_medkit"):
		_use_medkit()
	if Input.is_action_just_pressed("command_follow"):
		get_tree().call_group("squad", "cmd_follow")
		Events.toast.emit("\"Squad — on me.\"")
	if Input.is_action_just_pressed("command_wait"):
		get_tree().call_group("squad", "cmd_wait")
		Events.toast.emit("\"Squad — hold here.\"")


## ---------------------------------------------------------------------------
## Shooting (hitscan + tracer)
## ---------------------------------------------------------------------------

func _try_shoot() -> void:
	if _fire_cooldown_left > 0.0 or _reloading:
		return
	if mag_ammo <= 0:
		Events.toast.emit("*click* — out of rounds.")
		return

	mag_ammo -= 1
	_emit_ammo()
	_fire_cooldown_left = FIRE_COOLDOWN
	_head.rotation.x += 0.014  # small visual recoil kick

	var space := get_world_3d().direct_space_state
	var from := _camera.global_position
	var to := from - _camera.global_transform.basis.z * 300.0
	var query := PhysicsRayQueryParameters3D.create(from, to, SHOOT_MASK, [get_rid()])
	var hit := space.intersect_ray(query)

	_spawn_tracer(from - _camera.global_transform.basis.z * 0.4,
		hit["position"] if hit else to)

	# Gunfire is noise: every enemy within earshot reacts.
	Events.shot_fired.emit(global_position)

	if hit and hit["collider"] is Enemy:
		var dmg := BASE_DAMAGE + MetaProfile.damage_bonus()
		hit["collider"].take_damage(dmg, global_position)
		Events.hit_confirmed.emit()


func _spawn_tracer(from: Vector3, to: Vector3) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_add_vertex(from)
	mesh.surface_add_vertex(to)
	mesh.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.9, 0.5, 0.7)
	mi.material_override = m
	get_tree().current_scene.add_child(mi)
	get_tree().create_timer(0.06).timeout.connect(mi.queue_free)


func _reload() -> void:
	if _reloading or mag_ammo == MAG_SIZE:
		return
	if GameState.ammo_reserve <= 0:
		Events.toast.emit("No rounds left. Scavenge or reset and know better.")
		return
	_reloading = true
	Events.toast.emit("Reloading...")
	await get_tree().create_timer(RELOAD_TIME).timeout
	if is_dead:
		return
	var take := mini(MAG_SIZE - mag_ammo, GameState.ammo_reserve)
	if GameState.use_ammo(take):
		mag_ammo += take
	_reloading = false
	_emit_ammo()


func _use_medkit() -> void:
	if health >= MAX_HEALTH:
		Events.toast.emit("You're already patched up.")
		return
	if not GameState.use_medkit():
		Events.toast.emit("No medkits left.")
		return
	health = MAX_HEALTH
	Events.player_health_changed.emit(health, MAX_HEALTH)
	MetaProfile.add_skill_xp("first_aid", 15)
	Events.toast.emit("Medkit used.")


## ---------------------------------------------------------------------------
## Damage / death (death = loop trigger, handled by LoopManager)
## ---------------------------------------------------------------------------

func take_damage(dmg: float, _from_position: Vector3 = Vector3.ZERO) -> void:
	if is_dead or god_mode:
		return
	health -= dmg
	_time_since_damage = 0.0
	Events.player_health_changed.emit(health, MAX_HEALTH)
	Events.player_damaged.emit()
	if health <= 0.0:
		_die()


func _die() -> void:
	is_dead = true
	set_physics_process(false)
	_set_mouse_captured(false)
	Events.player_died.emit("Killed in action")


## ---------------------------------------------------------------------------
## Stealth / interaction
## ---------------------------------------------------------------------------

## Multiplier enemies apply to their vision range when looking at YOU.
func stealth_multiplier() -> float:
	var m := 1.0
	if is_crouching:
		m *= 0.6
	m *= MetaProfile.detection_multiplier()
	return m


func _handle_interaction() -> void:
	var space := get_world_3d().direct_space_state
	var from := _camera.global_position
	var to := from - _camera.global_transform.basis.z * INTERACT_RANGE
	var query := PhysicsRayQueryParameters3D.create(from, to, INTERACT_MASK, [get_rid()])
	var hit := space.intersect_ray(query)

	var prompt := ""
	if hit and hit["collider"] is Node and (hit["collider"] as Node).is_in_group("interactable"):
		var target := hit["collider"] as Node
		prompt = target.get_interaction_prompt()
		if prompt != "" and Input.is_action_just_pressed("interact"):
			target.interact(self)
	Events.interaction_prompt_changed.emit(prompt)


func _emit_ammo() -> void:
	Events.player_ammo_changed.emit(mag_ammo, GameState.ammo_reserve)
