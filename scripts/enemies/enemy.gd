class_name Enemy
extends CharacterBody3D
## ============================================================================
## ENEMY — waypoint-patrolling soldier with simple senses.
## ----------------------------------------------------------------------------
## STATES:
##   PATROL  walk waypoints (deterministic layout => loop learning matters)
##   ALERT   heard/saw something: freeze and face the disturbance, then go look
##   SEARCH  walk to the last known position, look around, give up -> PATROL
##   CHASE   target acquired: close in and fire
##
## SENSES
##   Vision: cone (FOV_DEG) + range, range shrinks at dusk/night, and against
##   the PLAYER is scaled by their stealth multiplier (crouch + meta skill).
##   Hearing: every Events.shot_fired within HEAR_RADIUS moves them to ALERT
##   toward the shot. Suppressed weapons later can simply skip that signal.
##
## LOOP INTEGRATION
## Enemies are scene-built fresh every loop and patrol deterministic waypoints
## — this is deliberate: a player who memorizes the farm road at dusk is
## being rewarded for meta-knowledge, exactly like the design asks.
## ============================================================================

enum State { PATROL, ALERT, SEARCH, CHASE }

const PATROL_SPEED := 2.2
const CHASE_SPEED := 4.2
const ATTACK_RANGE := 11.0
const FIRE_INTERVAL := 1.6
const HIT_CHANCE_DAY := 0.30
const HIT_CHANCE_NIGHT := 0.18
const DAMAGE := 12.0
const VISION_RANGE_DAY := 30.0
const VISION_RANGE_NIGHT := 14.0
const FOV_DEG := 100.0
const HEAR_RADIUS := 60.0
const LOSE_SIGHT_TIME := 5.0
const MAX_HEALTH := 60.0

var patrol_points: Array[Vector3] = []
var health := MAX_HEALTH

var state: State = State.PATROL
var _waypoint := 0
var _vision_acc := 0.0
var _fire_acc := 0.0
var _target: Node3D = null
var _last_known := Vector3.ZERO
var _lost_time := 0.0
var _alert_timer := 0.0
var _alert_pos := Vector3.ZERO
var _search_look_timer := 0.0
var _dead := false

var _mesh_root: Node3D
var _body_mesh: MeshInstance3D     # torso — flashed red on hit
var _body_mat: StandardMaterial3D
var _hp_label: Label3D             # floating HP readout, shown once damaged


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	_build_visuals()
	Events.shot_fired.connect(_on_shot_fired)


func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	col.shape = capsule
	add_child(col)

	_mesh_root = Node3D.new()
	add_child(_mesh_root)

	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.35
	body_mesh.height = 1.5
	body.mesh = body_mesh
	body.position.y = 0.75
	_body_mat = _flat_mat(Color(0.36, 0.38, 0.33))
	body.material_override = _body_mat
	_mesh_root.add_child(body)
	_body_mesh = body

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.16
	head_mesh.height = 0.32
	head.mesh = head_mesh
	head.position.y = 1.62
	head.material_override = _flat_mat(Color(0.82, 0.68, 0.56))
	_mesh_root.add_child(head)

	var helmet := MeshInstance3D.new()
	var helmet_mesh := CylinderMesh.new()
	helmet_mesh.top_radius = 0.19
	helmet_mesh.bottom_radius = 0.21
	helmet_mesh.height = 0.14
	helmet.mesh = helmet_mesh
	helmet.position.y = 1.72
	helmet.material_override = _flat_mat(Color(0.25, 0.26, 0.22))
	_mesh_root.add_child(helmet)

	# Red chest patch: instantly readable enemy silhouette at greybox quality.
	var patch := MeshInstance3D.new()
	var patch_mesh := BoxMesh.new()
	patch_mesh.size = Vector3(0.28, 0.1, 0.05)
	patch.mesh = patch_mesh
	patch.position = Vector3(0, 1.15, -0.34)
	patch.material_override = _flat_mat(Color(0.65, 0.12, 0.1))
	_mesh_root.add_child(patch)

	# Floating HP readout for prototype legibility (hidden until first hit).
	_hp_label = Label3D.new()
	_hp_label.font_size = 36
	_hp_label.pixel_size = 0.004
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_label.position.y = 2.2
	_hp_label.modulate = Color(1.0, 0.55, 0.45)
	_hp_label.visible = false
	add_child(_hp_label)


func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


## ---------------------------------------------------------------------------
## Simulation
## ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if not is_on_floor():
		velocity.y -= 14.0 * delta

	_vision_acc += delta
	if _vision_acc >= 0.25:
		_vision_acc = 0.0
		_vision_check()

	match state:
		State.PATROL:
			_do_patrol(delta)
		State.ALERT:
			_do_alert(delta)
		State.SEARCH:
			_do_search(delta)
		State.CHASE:
			_do_chase(delta)
	move_and_slide()


func _do_patrol(_delta: float) -> void:
	if patrol_points.is_empty():
		return
	var target := patrol_points[_waypoint]
	var to_target := target - global_position
	to_target.y = 0.0
	if to_target.length() < 1.0:
		_waypoint = (_waypoint + 1) % patrol_points.size()
		return
	var dir := to_target.normalized()
	velocity.x = dir.x * PATROL_SPEED
	velocity.z = dir.z * PATROL_SPEED
	_face_direction(dir)


func _do_alert(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_face_direction(_alert_pos - global_position)
	_alert_timer -= delta
	if _alert_timer <= 0.0:
		state = State.SEARCH
		_search_look_timer = 3.0


func _do_search(delta: float) -> void:
	var to_pos := _alert_pos - global_position
	to_pos.y = 0.0
	if to_pos.length() > 1.0:
		var dir := to_pos.normalized()
		velocity.x = dir.x * PATROL_SPEED
		velocity.z = dir.z * PATROL_SPEED
		_face_direction(dir)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		rotation.y += delta * 1.6  # sweep the area, looking around
		_search_look_timer -= delta
		if _search_look_timer <= 0.0:
			state = State.PATROL


func _do_chase(delta: float) -> void:
	if _target == null or not is_instance_valid(_target) or not _target_alive():
		state = State.SEARCH
		_alert_pos = _last_known
		_search_look_timer = 3.0
		_target = null
		return

	var to_target := _target.global_position - global_position
	var dist := to_target.length()
	if _can_see(_target):
		_lost_time = 0.0
		_last_known = _target.global_position
	else:
		_lost_time += delta
		if _lost_time > LOSE_SIGHT_TIME:
			state = State.SEARCH
			_alert_pos = _last_known
			_search_look_timer = 3.0
			_target = null
			return

	if dist > ATTACK_RANGE:
		var dir := to_target.normalized()
		velocity.x = dir.x * CHASE_SPEED
		velocity.z = dir.z * CHASE_SPEED
		_face_direction(dir)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		_face_direction(to_target)
		_fire_acc += delta
		if _fire_acc >= FIRE_INTERVAL:
			_fire_acc = 0.0
			_fire(_target)


func _fire(target: Node3D) -> void:
	Events.shot_fired.emit(global_position)
	var hit_chance := HIT_CHANCE_NIGHT if TimeManager.is_dark() else HIT_CHANCE_DAY
	if randf() < hit_chance:
		target.take_damage(DAMAGE, global_position)


func _face_direction(dir: Vector3) -> void:
	if dir.length_squared() > 0.001:
		var target_yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerpf(rotation.y, target_yaw, 0.15)


## ---------------------------------------------------------------------------
## Senses
## ---------------------------------------------------------------------------

func _vision_check() -> void:
	if state == State.CHASE:
		return
	var best_node: Node3D = null
	var best_dist := INF
	for node in _candidate_targets():
		var dist := global_position.distance_to(node.global_position)
		if dist < best_dist and _can_see(node):
			best_dist = dist
			best_node = node
	if best_node != null:
		_target = best_node
		_last_known = best_node.global_position
		_lost_time = 0.0
		state = State.CHASE
		Events.toast.emit("You've been spotted!" if _target is Player else "A squadmate was spotted!")


func _candidate_targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for p in get_tree().get_nodes_in_group("player"):
		if p.is_dead:
			continue
		out.append(p)
	for s in get_tree().get_nodes_in_group("squad"):
		if s.state == s.State.DEAD:
			continue
		out.append(s)
	return out


func _target_alive() -> bool:
	if _target is Player:
		return not _target.is_dead
	if _target is SquadMember:
		return _target.state != _target.State.DEAD
	return false


func _can_see(node: Node3D) -> bool:
	var dark := TimeManager.is_dark()
	var range_now := VISION_RANGE_NIGHT if dark else VISION_RANGE_DAY
	## Stealth applies only against the player (crouch + quiet-movement skill).
	if node is Player:
		range_now *= node.stealth_multiplier()

	var to_node := node.global_position - global_position
	if to_node.length() > range_now:
		return false

	## FOV cone — except once chasing, they're fully alert (360°).
	if state != State.CHASE:
		var forward := -global_transform.basis.z
		if forward.dot(to_node.normalized()) < cos(deg_to_rad(FOV_DEG * 0.5)):
			return false

	## Line of sight: anything solid (world layer) between us and them.
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 1.4,
		node.global_position + Vector3.UP * 1.2, 1)
	return space.intersect_ray(query).is_empty()


func _on_shot_fired(pos: Vector3) -> void:
	if _dead:
		return
	if global_position.distance_to(pos) < HEAR_RADIUS:
		alert_to(pos)


## ---------------------------------------------------------------------------
## Reactions / damage
## ---------------------------------------------------------------------------

func alert_to(pos: Vector3) -> void:
	if _dead or state == State.CHASE:
		return
	state = State.ALERT
	_alert_pos = pos
	_alert_timer = 2.0


func take_damage(dmg: float, from_position: Vector3 = Vector3.ZERO) -> void:
	if _dead:
		return
	health -= dmg
	_flash_hit()
	alert_to(from_position)
	if health <= 0.0:
		_die()


## Visual feedback so every hit is readable: torso flashes red and a small
## floating HP number appears above the helmet.
func _flash_hit() -> void:
	if is_instance_valid(_hp_label):
		_hp_label.text = "%d/%d" % [maxi(int(health), 0), int(MAX_HEALTH)]
		_hp_label.visible = true
	if _body_mat != null:
		_body_mat.albedo_color = Color(1.0, 0.3, 0.25)
		get_tree().create_timer(0.12).timeout.connect(func():
			if _body_mat != null:
				_body_mat.albedo_color = Color(0.36, 0.38, 0.33))


func _die() -> void:
	_dead = true
	if is_instance_valid(_hp_label):
		_hp_label.visible = false
	remove_from_group("enemies")
	collision_layer = 0
	set_physics_process(false)
	_mesh_root.rotation_degrees.x = -90.0
	Events.shot_fired.disconnect(_on_shot_fired)
	MetaProfile.add_skill_xp("marksmanship", 35)
	Events.toast.emit("Enemy down.")


func is_alive() -> bool:
	return not _dead
