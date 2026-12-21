class_name SquadMember
extends CharacterBody3D
## ============================================================================
## SQUAD MEMBER — one of the four soldiers cut off behind enemy lines.
## ----------------------------------------------------------------------------
## STATES: FOLLOW (move with player) / WAIT (hold position) / WOUNDED (down,
## needs bandaging) / DEAD (gone until the next loop).
##
## RELATIONSHIP INTEGRATION
## Members are RelationshipManager clients: every meaningful interaction here
## feeds trust/flags there (first contact, fought_beside, bandaged_by_player).
## Their intimacy gate config lives in their CharacterData resource.
##
## COMBAT
## Members auto-fire at visible enemies every few seconds while healthy —
## enough to feel like a squad, simple enough to tune in one constant block.
## Firing near the player sets "fought_beside" (shared danger => trust).
## ============================================================================

enum State { FOLLOW, WAIT, WOUNDED, DEAD }

const FOLLOW_SPEED := 4.6
const CATCHUP_SPEED := 6.5
const FOLLOW_STOP_DISTANCE := 2.6
const GRAVITY := 14.0
const MAX_HEALTH := 100.0
const WOUNDED_THRESHOLD := 30.0

const SHOOT_INTERVAL := 2.2
const SHOOT_RANGE := 35.0
const SHOOT_HIT_CHANCE := 0.45
const SHOOT_DAMAGE := 12.0

## One small trust moment per member per loop at the campfire ("quiet word").
const QUIET_WORD_TRUST := 3.0
## NOTE: keys are the STABLE internal ids (see CharacterData.id); the display
## names live in resources/characters/*.tres and may be renamed freely.
const CAMPFIRE_LINES := {
	"harlan": "\"Watch rotations, then sleep. That's an order. ...Good work today.\"",
	"elias": "\"You ever think about what's over that ridge? ...Yeah. Me neither.\"",
	"reyes": "\"Your pulse is steady. Talk to me when it isn't. ...And thanks. For earlier.\"",
	"vance": "(She nods at the fire and shifts so you can see the treeline. Somehow, that's a whole conversation.)",
}

var data: CharacterData
var player: Player                 # set by main.gd at spawn
var form_offset := Vector3.ZERO    # slot in the formation (main.gd assigns)
var state: State = State.WAIT
var health := MAX_HEALTH

var _shoot_acc := 0.0
var _mesh_root: Node3D
var _bandaging := false


func _ready() -> void:
	add_to_group("squad")
	add_to_group("interactable")
	collision_layer = 8
	collision_mask = 1
	if data == null:
		push_error("SquadMember spawned without CharacterData!")
		return
	_build_visuals()


## ---------------------------------------------------------------------------
## Visuals (GLB character body if the asset exists, capsule greybox fallback)
## ----------------------------------------------------------------------------

## Target height for imported BG3 bodies, in meters.
const VISUAL_HEIGHT := 1.72
## glTF forward (+Z) vs the game's forward (-Z). Adjusted after checking the
## exported models; if a character faces the wrong way in game, flip this.
const MODEL_YAW_OFFSET := PI

func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	col.shape = capsule
	add_child(col)

	_mesh_root = Node3D.new()
	add_child(_mesh_root)

	if not _attach_glb_visual():
		_build_capsule_visual()

	var tag := Label3D.new()
	tag.text = data.display_name
	tag.font_size = 40
	tag.pixel_size = 0.004
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.1
	tag.modulate = data.base_color.lightened(0.4)
	add_child(tag)


## Tries to attach the character's exported GLB body. Returns false when the
## asset isn't there yet (capsule fallback keeps the game fully playable).
func _attach_glb_visual() -> bool:
	var asset_id := data.visual_asset_id if data.visual_asset_id != "" else data.id
	var path := "res://assets/characters/%s.glb" % asset_id
	if not ResourceLoader.exists(path):
		return false
	var packed: PackedScene = load(path)
	if packed == null:
		return false
	var visual := packed.instantiate()
	_mesh_root.add_child(visual)

	# Normalize: scale to VISUAL_HEIGHT and plant the feet at y=0.
	var aabb := _merged_aabb(visual)
	if aabb.size.y > 0.01:
		var s := VISUAL_HEIGHT / aabb.size.y
		visual.scale = Vector3.ONE * s
		visual.position = Vector3(0.0, -aabb.position.y * s, 0.0)
	visual.rotation.y = MODEL_YAW_OFFSET
	return true


## Union of all MeshInstance3D AABBs under `node` (bind pose — good enough
## for scaling a static character).
func _merged_aabb(node: Node) -> AABB:
	var total := AABB()
	var first := true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var box: AABB = mi.get_aabb()
			# Transform into _mesh_root space:
			var xform := _mesh_root.global_transform.affine_inverse() * mi.global_transform
			box = xform * box
			if first:
				total = box
				first = false
			else:
				total = total.merge(box)
		for c in n.get_children():
			stack.append(c)
	return total


func _build_capsule_visual() -> void:
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.35
	body_mesh.height = 1.5
	body.mesh = body_mesh
	body.position.y = 0.75
	body.material_override = _flat_mat(data.base_color)
	_mesh_root.add_child(body)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.16
	head_mesh.height = 0.32
	head.mesh = head_mesh
	head.position.y = 1.62
	head.material_override = _flat_mat(Color(0.85, 0.7, 0.58))
	_mesh_root.add_child(head)

	var helmet := MeshInstance3D.new()
	var helmet_mesh := CylinderMesh.new()
	helmet_mesh.top_radius = 0.19
	helmet_mesh.bottom_radius = 0.21
	helmet_mesh.height = 0.14
	helmet.mesh = helmet_mesh
	helmet.position.y = 1.72
	helmet.material_override = _flat_mat(Color(0.24, 0.28, 0.2))
	_mesh_root.add_child(helmet)


func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


## ---------------------------------------------------------------------------
## Simulation
## ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	match state:
		State.FOLLOW:
			_do_follow(delta)
		State.WAIT, State.WOUNDED:
			velocity.x = 0.0
			velocity.z = 0.0
	move_and_slide()

	if state != State.WOUNDED:
		_shoot_acc += delta
		if _shoot_acc >= SHOOT_INTERVAL:
			_shoot_acc = 0.0
			_try_shoot()


func _do_follow(_delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.is_dead:
		return
	var target := player.global_position + form_offset
	var to_target := target - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	if dist > FOLLOW_STOP_DISTANCE:
		var speed := CATCHUP_SPEED if dist > 10.0 else FOLLOW_SPEED
		var dir := to_target.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		_face_direction(dir)
	else:
		velocity.x = 0.0
		velocity.z = 0.0


func _face_direction(dir: Vector3) -> void:
	if dir.length_squared() > 0.001:
		var target_yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerpf(rotation.y, target_yaw, 0.2)


## ---------------------------------------------------------------------------
## Squad fire (auto, light)
## ---------------------------------------------------------------------------

func _try_shoot() -> void:
	if player == null or player.is_dead:
		return
	var nearest: Node = null
	var best := SHOOT_RANGE
	for e in get_tree().get_nodes_in_group("enemies"):
		var dist: float = global_position.distance_to(e.global_position)
		if dist < best and _has_line_of_sight(e.global_position + Vector3.UP):
			best = dist
			nearest = e
	if nearest == null:
		return

	Events.shot_fired.emit(global_position)
	if randf() < SHOOT_HIT_CHANCE:
		nearest.take_damage(SHOOT_DAMAGE, global_position)

	## Shared danger => trust. Fires only once per loop per member.
	if not Relationships.has_flag(data.id, "fought_beside") \
			and global_position.distance_to(player.global_position) < 20.0:
		Relationships.set_flag(data.id, "fought_beside")
		Relationships.adjust(data.id, 10.0, "%s fights better with you close." % data.display_name)


func _has_line_of_sight(to: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 1.4, to, 1)
	return space.intersect_ray(query).is_empty()


## ---------------------------------------------------------------------------
## Damage / wounds / death
## ---------------------------------------------------------------------------

func take_damage(dmg: float, _from_position: Vector3 = Vector3.ZERO) -> void:
	if state == State.DEAD:
		return
	health -= dmg
	if health <= 0.0:
		_die()
	elif health <= WOUNDED_THRESHOLD and state != State.WOUNDED:
		_go_wounded()


func _go_wounded() -> void:
	state = State.WOUNDED
	_mesh_root.rotation_degrees.x = -90.0  # fall over
	Events.squad_member_state_changed.emit(data.id, state)
	Events.toast.emit("%s is hit and can't move! Get to them." % data.display_name)


func _die() -> void:
	state = State.DEAD
	health = 0.0
	_mesh_root.rotation_degrees.x = -90.0
	Events.squad_member_down.emit(data.id)
	Events.squad_member_state_changed.emit(data.id, state)
	Events.toast.emit("%s has fallen. (They'll be there next loop. You won't forget.)"
		% data.display_name)


## Healed by the player's bandage channel (see interact()).
func healed_by_player() -> void:
	health = 70.0
	state = State.FOLLOW
	_mesh_root.rotation_degrees.x = 0.0
	Events.squad_member_state_changed.emit(data.id, state)
	Events.toast.emit("%s: \"I can walk. Let's move.\"" % data.display_name)


## ---------------------------------------------------------------------------
## Interaction / commands
## ---------------------------------------------------------------------------

func get_interaction_prompt() -> String:
	match state:
		State.DEAD:
			return ""
		State.WOUNDED:
			return "Bandage %s" % data.display_name
		State.FOLLOW:
			return "%s — order: hold position" % data.display_name
		_:
			# At the camp at night the interaction becomes personal.
			if _near_campfire():
				if Relationships.check_intimacy_window(data.id)["allowed"]:
					return "Sit with %s by the fire" % data.display_name
				return "Share a quiet word with %s" % data.display_name
			return "%s — order: follow me" % data.display_name


## At the established camp within the firelight, after dark.
func _near_campfire() -> bool:
	if not GameState.has_flag("camp_established") or not TimeManager.is_night():
		return false
	var camps := get_tree().get_nodes_in_group("camp_site")
	if camps.is_empty():
		return false
	return global_position.distance_to(camps[0].global_position) <= 14.0


func interact(_player: Player) -> void:
	match state:
		State.DEAD:
			return
		State.WOUNDED:
			_start_bandage()
		_:
			# First contact counts whether they join or hold.
			GameState.complete_objective("find_" + data.id)
			if not Relationships.has_flag(data.id, "contacted"):
				Relationships.set_flag(data.id, "contacted")
				Relationships.adjust(data.id, 10.0, "%s: \"Good to see a friendly face.\"" % data.display_name)
			if _near_campfire():
				# Night at the fire: intimacy window if open, else a small
				# trust-building moment. The stats panel (C) shows exactly
				# what each gate is missing.
				if Relationships.check_intimacy_window(data.id)["allowed"]:
					Relationships.start_intimate_scene(data.id)
				else:
					_quiet_word()
			elif state == State.FOLLOW:
				cmd_wait()
			else:
				cmd_follow_me()


## A small, repeatable-content-light bonding beat: once per member per loop.
func _quiet_word() -> void:
	if not Relationships.has_flag(data.id, "talked_by_fire"):
		Relationships.set_flag(data.id, "talked_by_fire")
		Relationships.adjust(data.id, QUIET_WORD_TRUST, CAMPFIRE_LINES.get(data.id, "..."))
	else:
		Events.toast.emit("You sit in comfortable silence. It helps.")


func _start_bandage() -> void:
	if _bandaging:
		return
	_bandaging = true
	Events.toast.emit("Bandaging %s ... (first aid)" % data.display_name)
	## First-aid meta skill speeds this channel up.
	var t := 2.2 / (1.0 + MetaProfile.first_aid_bonus())
	await get_tree().create_timer(t).timeout
	_bandaging = false
	if state != State.WOUNDED:
		return  # died mid-bandage (or the loop reset)
	healed_by_player()
	Relationships.set_flag(data.id, "bandaged_by_player")
	Relationships.adjust(data.id, 18.0, "You patched %s up yourself." % data.display_name)
	MetaProfile.add_skill_xp("first_aid", 40)


func cmd_follow_me() -> void:
	if state == State.DEAD or state == State.WOUNDED:
		return
	state = State.FOLLOW
	Events.squad_member_state_changed.emit(data.id, state)
	Events.toast.emit("%s: \"On your flank.\"" % data.display_name)


func cmd_wait() -> void:
	if state == State.DEAD or state == State.WOUNDED:
		return
	state = State.WAIT
	Events.squad_member_state_changed.emit(data.id, state)
	Events.toast.emit("%s: \"Holding here.\"" % data.display_name)
