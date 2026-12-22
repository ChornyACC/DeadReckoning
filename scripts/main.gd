extends Node3D
## Test-area bootstrap. The world is built in code so every loop reset recreates it identically.

func _ready() -> void:
	_build_environment()
	_build_ground_and_props()
	var player := Player.new()
	player.name = "Player"
	player.position = Vector3(14.0, 0.5, -12.0)
	player.rotation.y = PI / 2.0
	add_child(player)
	_build_actors()
	var hud := GameHUD.new()
	hud.name = "HUD"
	add_child(hud)
	var debug_menu := DebugMenu.new()
	debug_menu.name = "DebugMenu"
	add_child(debug_menu)

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45.0, -30.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)

func _build_ground_and_props() -> void:
	_add_box("Ground", Vector3(0, -0.5, 0), Vector3(100, 1, 140), Color(0.32, 0.38, 0.22))
	var road := MeshInstance3D.new()
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(6, 0.05, 140)
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.35, 0.3, 0.25)
	road_mesh.material = road_mat
	road.mesh = road_mesh
	road.position.y = 0.03
	add_child(road)
	_add_box("WreckedTruck", Vector3(4.5, 1.0, -8.0), Vector3(2.6, 2.0, 6.0), Color(0.25, 0.28, 0.2))
	_add_box("TruckBed", Vector3(4.5, 0.4, -3.0), Vector3(2.6, 0.8, 3.0), Color(0.22, 0.24, 0.18))
	for i in 24:
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var tree_pos := Vector3(side * (10.0 + float((i * 7) % 18)), 2.0, -55.0 + float(i) * 4.6)
		_add_box("Tree%d" % i, tree_pos, Vector3(0.6, 4.0, 0.6), Color(0.25, 0.17, 0.1))

func _build_farmstead() -> void:
	var wall := Color(0.55, 0.45, 0.32)
	_add_box("FarmBack", Vector3(-36.0, 1.5, -46.0), Vector3(8, 3, 0.3), wall)
	_add_box("FarmLeft", Vector3(-40.0, 1.5, -42.0), Vector3(0.3, 3, 8), wall)
	_add_box("FarmRight", Vector3(-32.0, 1.5, -42.0), Vector3(0.3, 3, 8), wall)
	_add_box("FarmFrontL", Vector3(-38.5, 1.5, -38.0), Vector3(3, 3, 0.3), wall)
	_add_box("FarmFrontR", Vector3(-33.5, 1.5, -38.0), Vector3(3, 3, 0.3), wall)
	_add_box("FarmRoof", Vector3(-36.0, 3.1, -42.0), Vector3(8.6, 0.2, 8.6), Color(0.35, 0.22, 0.15))
	var satchel := RouteSatchel.new()
	satchel.name = "RouteSatchel"
	satchel.position = Vector3(-36.0, 0.2, -44.5)
	_add_body_shape(satchel, _box_mesh(Vector3(0.5, 0.3, 0.3), Color(0.4, 0.28, 0.15)), BoxShape3D.new(), Vector3.ZERO, Vector3(0.6, 0.4, 0.4))
	add_child(satchel)

func _build_checkpoint() -> void:
	_add_box("CheckpointBarrier", Vector3(-1.5, 0.6, 40.0), Vector3(3.0, 0.15, 0.15), Color(0.7, 0.7, 0.7))
	_add_box("CheckpointHut", Vector3(7.0, 1.5, 42.0), Vector3(3.0, 3.0, 3.0), Color(0.4, 0.35, 0.3))
	var letter := ClueItem.new()
	letter.name = "CheckpointLetter"
	letter.prompt = "[E] Read the letter"
	letter.knowledge_id = "checkpoint_brother"
	letter.first_text = "A letter on the hut's crate, from a brother at the northern communications post: the line there has been dead for three days and he fears the worst."
	letter.repeat_text = "The letter from her brother at the northern post."
	letter.position = Vector3(5.0, 0.25, 40.2)
	_add_body_shape(letter, _box_mesh(Vector3(0.4, 0.5, 0.4), Color(0.6, 0.5, 0.35)), BoxShape3D.new(), Vector3.ZERO, Vector3(0.5, 0.5, 0.5))
	add_child(letter)
	var note := ClueItem.new()
	note.name = "HutNote"
	note.prompt = "[E] Read the note"
	note.knowledge_id = "facility_password"
	note.first_text = "A note pinned in the hut window: \"Facility door code this week: %s.\"" % FacilityDoor.CODE
	note.repeat_text = "The note with the facility door code: %s." % FacilityDoor.CODE
	note.position = Vector3(5.0, 0.25, 43.6)
	_add_body_shape(note, _box_mesh(Vector3(0.4, 0.5, 0.4), Color(0.7, 0.65, 0.5)), BoxShape3D.new(), Vector3.ZERO, Vector3(0.5, 0.5, 0.5))
	add_child(note)
	var soldier := SpeakerNpc.new()
	soldier.name = "CheckpointSoldier"
	soldier.speaker_id = "checkpoint_soldier"
	soldier.prompt = "[E] Talk to the soldier"
	soldier.body_color = Color(0.35, 0.4, 0.25)
	soldier.position = Vector3(2.0, 0.0, 40.0)
	add_child(soldier)

func _build_passage() -> void:
	var hatch := PassageHatch.new()
	hatch.name = "PassageHatch"
	hatch.position = Vector3(24.0, 0.1, 30.0)
	hatch.exit_position = Vector3(18.0, 0.5, 54.0)
	_add_body_shape(hatch, _box_mesh(Vector3(1.4, 0.2, 1.4), Color(0.2, 0.22, 0.15)), BoxShape3D.new(), Vector3.ZERO, Vector3(1.4, 0.2, 1.4))
	add_child(hatch)

func _build_facility() -> void:
	var wall := Color(0.38, 0.4, 0.38)
	_add_box("FacBack", Vector3(18.0, 1.5, 68.0), Vector3(10, 3, 0.3), wall)
	_add_box("FacLeft", Vector3(13.0, 1.5, 64.0), Vector3(0.3, 3, 8), wall)
	_add_box("FacRight", Vector3(23.0, 1.5, 64.0), Vector3(0.3, 3, 8), wall)
	_add_box("FacFrontL", Vector3(14.75, 1.5, 60.0), Vector3(3.5, 3, 0.3), wall)
	_add_box("FacFrontR", Vector3(21.25, 1.5, 60.0), Vector3(3.5, 3, 0.3), wall)
	_add_box("FacRoof", Vector3(18.0, 3.1, 64.0), Vector3(10.6, 0.2, 8.6), Color(0.28, 0.3, 0.28))
	var door := FacilityDoor.new()
	door.name = "FacilityDoor"
	door.position = Vector3(18.0, 1.5, 60.0)
	_add_body_shape(door, _box_mesh(Vector3(3.0, 3.0, 0.2), Color(0.25, 0.25, 0.3)), BoxShape3D.new(), Vector3.ZERO, Vector3(3.0, 3.0, 0.2))
	add_child(door)
	var orders := ClueItem.new()
	orders.name = "OfficerOrders"
	orders.prompt = "[E] Read the orders"
	orders.knowledge_id = "officer_involvement"
	orders.first_text = "Orders on the desk, countersigned by a German officer who is not in our squad: the convoy, the road, the hour - handed over in advance."
	orders.repeat_text = "The officer's signed orders."
	orders.position = Vector3(18.0, 0.4, 66.5)
	_add_body_shape(orders, _box_mesh(Vector3(1.2, 0.8, 0.8), Color(0.45, 0.32, 0.2)), BoxShape3D.new(), Vector3.ZERO, Vector3(1.2, 0.8, 0.8))
	add_child(orders)

func _build_actors() -> void:
	_build_farmstead()
	_build_checkpoint()
	_build_passage()
	_build_facility()
	var medic := MedicNpc.new()
	medic.name = "Medic"
	medic.position = Vector3(8.0, 0.0, -8.0)
	add_child(medic)
	for schedule_id: String in ScheduleCatalog.ids():
		var patrol := RoadPatrol.new()
		patrol.schedule_id = schedule_id
		patrol.name = String(ScheduleCatalog.get_entry(schedule_id)["node_name"])
		patrol.player = get_node("Player") as Player
		add_child(patrol)

func _box_mesh(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	mesh.mesh = box
	return mesh

func _capsule_mesh(color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	capsule.material = mat
	mesh.mesh = capsule
	mesh.position.y = 0.9
	return mesh

func _add_body_shape(body: CollisionObject3D, mesh: MeshInstance3D, shape: Shape3D, shape_offset: Vector3, box_size: Vector3 = Vector3.ONE) -> void:
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	if shape is BoxShape3D:
		(shape as BoxShape3D).size = box_size
	elif shape is CapsuleShape3D:
		(shape as CapsuleShape3D).radius = 0.35
		(shape as CapsuleShape3D).height = 1.8
	collision.shape = shape
	collision.position = shape_offset
	body.add_child(collision)

func _add_box(node_name: String, pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	_add_body_shape(body, _box_mesh(size, color), BoxShape3D.new(), Vector3.ZERO, size)
	add_child(body)
