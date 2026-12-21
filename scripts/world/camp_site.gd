class_name CampSite
extends StaticBody3D
## ============================================================================
## CAMP SITE — the hidden camp marker, the day's endgame destination.
## ----------------------------------------------------------------------------
## Two jobs:
##   1. ESTABLISH CAMP (objective): requires the whole living squad gathered,
##      nobody wounded (bandage them first — rule stated in the prompt).
##      Establishing also sets the "shared_fire" trust flag for everyone
##      present and, if you still have rations, feeds them ("shared_food").
##   2. CAMPFIRE AT NIGHT: the intimacy window. Night + camp + trust + per-
##      character flags (via Relationships.check_intimacy_window) decide who
##      you can sit with. All actual scene content is a placeholder.
## ============================================================================

const GATHER_RADIUS := 14.0

var _fire_visuals: Node3D


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("camp_site")  # squad members & cheats find it here
	collision_layer = 16
	collision_mask = 0
	_build_visuals()


func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 2.0, 2.0)
	col.shape = shape
	add_child(col)

	# Marker post so the player can find the spot while scouting.
	var post := MeshInstance3D.new()
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.15, 2.0, 0.15)
	post.mesh = post_mesh
	post.position.y = 1.0
	post.material_override = _flat_mat(Color(0.35, 0.26, 0.16))
	add_child(post)

	var tag := Label3D.new()
	tag.text = "CAMP SITE"
	tag.font_size = 48
	tag.pixel_size = 0.005
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.6
	tag.modulate = Color(0.85, 0.8, 0.6)
	add_child(tag)


func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


## ---------------------------------------------------------------------------
## Squad helpers
## ---------------------------------------------------------------------------

## Returns [living_count, ready_count] — alive members present and unwounded.
func _squad_counts() -> Array[int]:
	var living := 0
	var ready := 0
	for m in get_tree().get_nodes_in_group("squad"):
		if m.state == m.State.DEAD:
			continue
		living += 1
		if m.state == m.State.WOUNDED:
			continue
		if m.global_position.distance_to(global_position) <= GATHER_RADIUS:
			ready += 1
	return [living, ready] as Array[int]


## ---------------------------------------------------------------------------
## Interaction
## ---------------------------------------------------------------------------

func get_interaction_prompt() -> String:
	if not GameState.has_flag("camp_established"):
		var counts := _squad_counts()
		if counts[0] == 0:
			return "Establish camp — but your squad is gone"
		if counts[1] < counts[0]:
			return "Establish camp — gather the squad here (%d/%d)" % [counts[1], counts[0]]
		return "Establish camp"
	if TimeManager.is_night():
		return "Sit by the fire"
	return ""


func interact(player: Player) -> void:
	if not GameState.has_flag("camp_established"):
		_establish(player)
	elif TimeManager.is_night():
		_fire_moment()


## ---------------------------------------------------------------------------
## Establishing camp
## ---------------------------------------------------------------------------

## CHEAT (dev console): force-establish camp, skipping all gathering checks.
func debug_establish() -> void:
	if GameState.has_flag("camp_established"):
		Events.toast.emit("CHEAT: camp is already established.")
		return
	GameState.set_flag("camp_established")
	GameState.complete_objective("camp")
	_spawn_fire()
	for m in get_tree().get_nodes_in_group("squad"):
		if m.state == m.State.DEAD:
			continue
		Relationships.set_flag(m.data.id, "shared_fire")
	Events.camp_established.emit()
	Events.toast.emit("CHEAT: camp established.")


func _establish(_player: Player) -> void:
	var counts := _squad_counts()
	if counts[0] == 0 or counts[1] < counts[0]:
		Events.toast.emit("The squad isn't here. Gather everyone first.")
		return

	GameState.set_flag("camp_established")
	GameState.complete_objective("camp")
	_spawn_fire()

	# Camp = fire = the first quiet window. Everyone present bonds.
	for m in get_tree().get_nodes_in_group("squad"):
		if m.state == m.State.DEAD:
			continue
		if m.global_position.distance_to(global_position) > GATHER_RADIUS:
			continue
		Relationships.set_flag(m.data.id, "shared_fire")
		Relationships.adjust(m.data.id, 6.0, "%s settles by your fire." % m.data.display_name)

	# Sharing what little you have is its own trust signal.
	if GameState.use_ration():
		for m in get_tree().get_nodes_in_group("squad"):
			if m.state == m.State.DEAD:
				continue
			if m.global_position.distance_to(global_position) <= GATHER_RADIUS:
				Relationships.set_flag(m.data.id, "shared_food")
				Relationships.adjust(m.data.id, 6.0, "You split your rations around.")
		Events.toast.emit("You put the last rations over the fire. It's something.")

	Events.camp_established.emit()
	Events.toast.emit("Camp established. Night is coming — and with it, quiet.")


func _spawn_fire() -> void:
	if _fire_visuals != null:
		return
	_fire_visuals = Node3D.new()
	_fire_visuals.position.y = 0.0
	add_child(_fire_visuals)

	# Generated log-ring/stones prop as the fire bed (falls back to nothing —
	# the level already built a stone circle in the clearing).
	var fire_bed_path := "res://assets/props/campfire.glb"
	if ResourceLoader.exists(fire_bed_path):
		var packed: PackedScene = load(fire_bed_path)
		if packed:
			_fire_visuals.add_child(packed.instantiate())

	# Glow
	var glow := MeshInstance3D.new()
	var glow_mesh := SphereMesh.new()
	glow_mesh.radius = 0.3
	glow_mesh.height = 0.6
	glow.mesh = glow_mesh
	glow.position.y = 0.4
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1.0, 0.55, 0.15)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(1.0, 0.5, 0.1)
	glow_mat.emission_energy_multiplier = 2.0
	glow.material_override = glow_mat
	_fire_visuals.add_child(glow)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.6, 0.25)
	light.light_energy = 2.5
	light.omni_range = 9.0
	light.position.y = 1.2
	_fire_visuals.add_child(light)

	# Simple ember particles (CPUParticles so no GPU requirements).
	var embers := CPUParticles3D.new()
	var ember_mesh := SphereMesh.new()
	ember_mesh.radius = 0.06
	ember_mesh.height = 0.12
	embers.mesh = ember_mesh
	embers.amount = 24
	embers.lifetime = 1.2
	embers.position.y = 0.4
	embers.direction = Vector3.UP
	embers.spread = 20.0
	embers.gravity = Vector3(0, 2.0, 0)
	embers.initial_velocity_min = 0.6
	embers.initial_velocity_max = 1.6
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.25
	var ember_mat := StandardMaterial3D.new()
	ember_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember_mat.albedo_color = Color(1.0, 0.5, 0.1)
	embers.material_override = ember_mat
	_fire_visuals.add_child(embers)


## ---------------------------------------------------------------------------
## The campfire moment (night intimacy window)
## ---------------------------------------------------------------------------

func _fire_moment() -> void:
	# Which living squadmates are here right now?
	var present: Array[String] = []
	for m in get_tree().get_nodes_in_group("squad"):
		if m.state == m.State.DEAD or m.state == m.State.WOUNDED:
			continue
		if m.global_position.distance_to(global_position) <= GATHER_RADIUS:
			present.append(m.data.id)

	var candidates := Relationships.get_intimacy_candidates(present)

	var options := []
	for cid in candidates:
		var who := Relationships.get_data(cid).display_name
		var action := func(): Relationships.start_intimate_scene(cid)
		options.append({"label": "Sit with %s" % who, "action": action})
	options.append({
		"label": "Just sit quietly",
		"action": func():
			Events.toast.emit("You watch the embers. Sleep takes you first.")
	})
	options.append({"label": "Stay up on watch", "action": Callable()})

	Events.dialogue_requested.emit({
		"speaker": "Campfire",
		"text": "The fire crackles low. It's the quietest hour you've had in days.",
		"options": options,
	})
