class_name LevelBuilder
extends Node3D
## ============================================================================
## LEVEL BUILDER — constructs the whole Day 1 greybox world in code.
## ----------------------------------------------------------------------------
## WHY CODE-BUILT: a procedural builder keeps the layout in ONE reviewable
## place, is trivially tweakable, and can never desync from a hand-edited
## .tscn. For a prototype this beats hand-authoring a scene file. When real
## art arrives (Kenney kits etc.), zones get replaced one by one with authored
## scenes while LAYOUT stays as the spawn/waypoint source of truth.
##
## DETERMINISM: a FIXED seed RNG. Same tree positions every loop — essential
## for a time-loop game where learning the terrain is the core progression.
##
## MAP (top-down, north = -Z):
##
##        N (-Z)
##   FARM ~~~~ woods ~~~ CAMP (hidden, NE)
##      \          |      /
##       \      ROAD     /  <- patrol C works the NE woods
##        \        |    /
##   woods  ~~~ wreckage ~~~ (player spawn, S)
##
##   * Spawn: ambush wreckage, road's south end.
##   * Squad is scattered: Elias near the wreckage, Harlan across the road
##     in the western trees, Reyes out east NEAR patrol C (risk!), Vance
##     hiding at the farm (furthest, but Marta is there).
##   * Crates: 2 at the wreckage, rest scattered along likely routes.
## ============================================================================

## Every named position lives here — the single source of truth for the map.
const LAYOUT := {
	"player_spawn": Vector3(0, 1.0, 62.0),
	"squad": {
		"harlan": Vector3(-28.0, 1.0, 8.0),
		"elias": Vector3(22.0, 1.0, 42.0),
		"reyes": Vector3(36.0, 1.0, -12.0),
		"vance": Vector3(-60.0, 1.0, -38.0),
	},
	"patrols": [
		{ "count": 2, "points": [
			Vector2(12.0, 25.0), Vector2(14.0, -15.0), Vector2(-4.0, -8.0) ] },
		{ "count": 2, "points": [
			Vector2(-52.0, -44.0), Vector2(-78.0, -70.0),
			Vector2(-56.0, -88.0), Vector2(-42.0, -60.0) ] },
		{ "count": 2, "points": [
			Vector2(30.0, -20.0), Vector2(48.0, -35.0), Vector2(40.0, -55.0) ] },
	],
	"crates": [
		{ "type": "ammo", "pos": Vector3(4.0, 0.0, 52.0) },
		{ "type": "medkit", "pos": Vector3(-9.0, 0.0, 55.0) },
		{ "type": "rations", "pos": Vector3(-64.0, 0.0, -46.0) },
		{ "type": "ammo", "pos": Vector3(50.0, 0.0, -54.0) },
		{ "type": "rations", "pos": Vector3(6.0, 0.0, -30.0) },
	],
	"marta": Vector3(-74.0, 1.0, -60.0),
	"camp_site": Vector3(56.0, 0.0, -62.0),
}

const WORLD_HALF := 100.0      # playable area is 200 x 200 m
const TREE_COUNT := 170
const RNG_SEED := 20251007     # fixed: the world must be identical every loop


func build() -> DirectionalLight3D:
	_build_environment()
	_build_ground_and_boundary()
	_build_road()
	_build_wreckage()
	_build_farm()
	_build_camp()
	_scatter_trees()
	_spawn_props()
	return _sun


## ---------------------------------------------------------------------------
## GLB props — generated assets (dev/make_props.py) with greybox fallback.
## Every prop GLB is built with its base at z=0 and centered on x/y, so
## placement is: position = ground point, no extra offset.
## ---------------------------------------------------------------------------

func _glb(name: String) -> Node3D:
	var path := "res://assets/props/%s.glb" % name
	if not ResourceLoader.exists(path):
		return null
	var packed: PackedScene = load(path)
	if packed == null:
		return null
	return packed.instantiate()


func _try_prop(name: String, pos: Vector3, yaw := 0.0) -> bool:
	var node := _glb(name)
	if node == null:
		return false
	node.position = pos
	node.rotation_degrees.y = yaw
	add_child(node)
	return true


## ---------------------------------------------------------------------------
## Sky, light, fog
## ---------------------------------------------------------------------------

var _sun: DirectionalLight3D


func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.42, 0.62)
	sky_mat.sky_horizon_color = Color(0.72, 0.72, 0.7)
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.35
	env.fog_enabled = true
	env.fog_density = 0.004
	env.fog_light_color = Color(0.6, 0.62, 0.6)
	world_env.environment = env
	add_child(world_env)

	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	add_child(_sun)


## ---------------------------------------------------------------------------
## Ground / boundary / road
## ---------------------------------------------------------------------------

func _build_ground_and_boundary() -> void:
	# Ground: top surface sits exactly at y = 0.
	_box(Vector3(0, -0.5, 0), Vector3(WORLD_HALF * 2.0, 1.0, WORLD_HALF * 2.0),
		Color(0.18, 0.26, 0.14))

	# Invisible boundary walls so nobody walks off the map.
	for side in [-1.0, 1.0]:
		_wall(Vector3(WORLD_HALF * side, 5.0, 0.0), Vector3(1.0, 10.0, WORLD_HALF * 2.0))
		_wall(Vector3(0.0, 5.0, WORLD_HALF * side), Vector3(WORLD_HALF * 2.0, 10.0, 1.0))


func _build_road() -> void:
	# Dirt road from the wreckage south-end up to the farm fork. No collision
	# (it's a decal-thin slab) so it never affects movement.
	_box(Vector3(0, 0.02, -12), Vector3(12, 0.08, 170),
		Color(0.3, 0.26, 0.2), false)


func _build_wreckage() -> void:
	# The ambush site. Burned-out trucks, debris, a crater, a smoldering barrel.
	if not _try_prop("ruined_truck", Vector3(-4, 0, 58), 10.0):
		_box(Vector3(-4, 1.0, 58), Vector3(2.4, 2.0, 5.6), Color(0.16, 0.2, 0.14))
		_box(Vector3(-4, 1.2, 61.6), Vector3(2.2, 1.6, 2.0), Color(0.14, 0.17, 0.12), true, 8.0)
	if not _try_prop("ruined_truck", Vector3(6, 0, 64), -24.0):
		_box(Vector3(6, 1.0, 64), Vector3(2.4, 2.0, 5.6), Color(0.2, 0.22, 0.16), true, -24.0)

	# Scattered debris chunks.
	for i in 10:
		var pos := Vector3(-12 + i * 2.4, 0.25, 48 + fmod(i * 7.3, 18.0))
		_box(pos, Vector3(0.8, 0.5, 0.6), Color(0.1, 0.1, 0.1), true, i * 23.0)

	# Crater: a flat dark cylinder.
	_cylinder(Vector3(2, 0.06, 50), 3.0, 0.12, Color(0.08, 0.07, 0.06))

	# Smoldering barrel with a warm light — the spawn's visual anchor.
	_cylinder(Vector3(-8, 0.55, 54), 0.4, 1.1, Color(0.3, 0.18, 0.1))
	var fire_light := OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.5, 0.2)
	fire_light.light_energy = 1.6
	fire_light.omni_range = 7.0
	fire_light.position = Vector3(-8, 1.6, 54)
	add_child(fire_light)


func _build_farm() -> void:
	# Barn with a gabled roof.
	_box(Vector3(-70, 2.5, -50), Vector3(10, 5, 8), Color(0.45, 0.2, 0.15))
	_roof_panel(Vector3(-70, 6.1, -52.2), 10.8, 5.2, 30.0)
	_roof_panel(Vector3(-70, 6.1, -47.8), 10.8, 5.2, -30.0)
	_box(Vector3(-70, 1.5, -45.9), Vector3(2.6, 3.0, 0.2), Color(0.12, 0.1, 0.08))

	# Farmhouse.
	_box(Vector3(-78, 1.75, -64), Vector3(7, 3.5, 6), Color(0.78, 0.74, 0.66))
	_roof_panel(Vector3(-78, 4.1, -65.4), 7.6, 4.0, 35.0)
	_roof_panel(Vector3(-78, 4.1, -62.6), 7.6, 4.0, -35.0)

	# Well + haystacks.
	_cylinder(Vector3(-71, 0.45, -57), 0.8, 0.9, Color(0.4, 0.4, 0.4))
	_cylinder(Vector3(-58, 0.6, -70), 1.0, 1.2, Color(0.75, 0.62, 0.25))
	_cylinder(Vector3(-55, 0.6, -74), 1.0, 1.2, Color(0.75, 0.62, 0.25))
	_cylinder(Vector3(-61, 0.6, -76), 1.0, 1.2, Color(0.75, 0.62, 0.25))

	# Fence lines marking the field.
	_fence(Vector3(-50, 0, -35), Vector3(-50, 0, -85))
	_fence(Vector3(-50, 0, -35), Vector3(-90, 0, -35))


func _build_camp() -> void:
	# Hidden camp clearing in the NE woods: log ring, rocks, fire pit stones.
	for i in 8:
		var angle := TAU * i / 8.0
		var pos: Vector3 = LAYOUT["camp_site"] \
			+ Vector3(cos(angle) * 3.0, 0.25, sin(angle) * 3.0)
		_box(pos, Vector3(2.2, 0.5, 0.5), Color(0.35, 0.26, 0.16), true, rad_to_deg(-angle))

	for i in 5:
		var angle2 := TAU * i / 5.0 + 0.4
		var rock_pos: Vector3 = LAYOUT["camp_site"] \
			+ Vector3(cos(angle2) * 6.5, 0.4, sin(angle2) * 6.5)
		if not _try_prop("rock", Vector3(rock_pos.x, 0.0, rock_pos.z), i * 51.0):
			_box(rock_pos, Vector3(1.6, 1.2, 1.4), Color(0.35, 0.36, 0.34), true, i * 51.0)

	# A couple of canvas tents give the camp some shelter and visual anchor.
	_try_prop("tent", LAYOUT["camp_site"] + Vector3(-4.5, 0, 3.5), 40.0)
	_try_prop("tent", LAYOUT["camp_site"] + Vector3(4.0, 0, 4.5), -25.0)

	# Fire pit stones at the center.
	for i in 6:
		var angle3 := TAU * i / 6.0
		var stone_pos: Vector3 = LAYOUT["camp_site"] \
			+ Vector3(cos(angle3) * 0.8, 0.15, sin(angle3) * 0.8)
		_box(stone_pos, Vector3(0.35, 0.3, 0.35), Color(0.3, 0.3, 0.3), false)


## ---------------------------------------------------------------------------
## Woods (deterministic scatter)
## ---------------------------------------------------------------------------

func _scatter_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = RNG_SEED

	var placed := 0
	var attempts := 0
	while placed < TREE_COUNT and attempts < TREE_COUNT * 6:
		attempts += 1
		var x := rng.randf_range(-WORLD_HALF + 4.0, WORLD_HALF - 4.0)
		var z := rng.randf_range(-WORLD_HALF + 4.0, WORLD_HALF - 4.0)
		if not _pos_is_clear(x, z):
			continue
		_tree(Vector3(x, 0, z), rng)
		placed += 1


## Keep trees off the road, the farm, the camp clearing and the spawn/wreckage.
func _pos_is_clear(x: float, z: float) -> bool:
	if absf(x) < 14.0:
		return false  # road corridor
	if x > -90.0 and x < -36.0 and z > -95.0 and z < -30.0:
		return false  # farm area
	if Vector2(x, z).distance_to(Vector2(56, -62)) < 18.0:
		return false  # camp clearing
	if Vector2(x, z).distance_to(Vector2(0, 60)) < 22.0:
		return false  # wreckage/spawn area
	return true


func _tree(pos: Vector3, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	# Generated prop first (pine/oak 50/50, deterministic via the seeded rng);
	# greybox fallback keeps the level complete without the assets.
	var prop_name := "pine_tree" if rng.randf() < 0.5 else "oak_tree"
	var prop := _glb(prop_name)
	if prop != null:
		prop.rotation_degrees.y = rng.randf_range(0.0, 360.0)
		root.add_child(prop)
	else:
		_greybox_tree(root, rng)

	# Trunk collision only: light, and lets players brush past foliage.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.4
	shape.height = 5.0
	col.shape = shape
	body.position.y = 2.5
	body.add_child(col)
	root.add_child(body)


## The original primitive tree, kept as the no-asset fallback.
func _greybox_tree(root: Node3D, rng: RandomNumberGenerator) -> void:

	# Trunk mesh
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.35
	trunk_mesh.height = 5.0
	trunk.mesh = trunk_mesh
	trunk.position.y = 2.5
	trunk.material_override = _flat_mat(Color(0.28, 0.2, 0.13))
	root.add_child(trunk)

	# Foliage: two stacked spheres with slight hue variance.
	var green := Color(0.12 + rng.randf() * 0.06, 0.28 + rng.randf() * 0.1, 0.1)
	for layer in [[5.4, 2.2], [6.9, 1.5]]:
		var blob := MeshInstance3D.new()
		var blob_mesh := SphereMesh.new()
		blob_mesh.radius = layer[1]
		blob_mesh.height = layer[1] * 2.0
		blob.mesh = blob_mesh
		blob.position.y = layer[0]
		blob.material_override = _flat_mat(green)
		root.add_child(blob)

	# Trunk collision only: light, and lets players brush past foliage.
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.4
	shape.height = 5.0
	col.shape = shape
	body.position.y = 2.5
	body.add_child(col)
	root.add_child(body)


## ---------------------------------------------------------------------------
## Props: crates, Marta, camp site
## ---------------------------------------------------------------------------

func _spawn_props() -> void:
	for crate_def in LAYOUT["crates"]:
		var crate := LootCrate.new()
		crate.loot_type = crate_def["type"]
		crate.position = crate_def["pos"]
		add_child(crate)

	var marta := Civilian.new()
	marta.position = LAYOUT["marta"]
	add_child(marta)

	var camp := CampSite.new()
	camp.position = LAYOUT["camp_site"]
	add_child(camp)


## ---------------------------------------------------------------------------
## Primitive helpers
## ---------------------------------------------------------------------------

func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


## Collidable (or decorative) box at pos. Returns the root node so callers
## can rotate/adjust it afterwards (used by the fence rails).
func _box(pos: Vector3, size: Vector3, color: Color, collide := true, rot_y := 0.0) -> Node3D:
	var root: Node3D
	if collide:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		root = sb
	else:
		root = Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y
	add_child(root)

	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _flat_mat(color)
	root.add_child(mi)

	if collide:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		root.add_child(col)
	return root


## Invisible wall (collision only).
func _wall(pos: Vector3, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = pos
	add_child(sb)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	sb.add_child(col)


func _cylinder(pos: Vector3, radius: float, height: float, color: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mi.mesh = mesh
	mi.material_override = _flat_mat(color)
	root.add_child(mi)


## Roof panel: a rotated slab.
func _roof_panel(pos: Vector3, length: float, width: float, tilt_x: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.x = tilt_x
	add_child(root)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(length, 0.25, width)
	mi.mesh = mesh
	mi.material_override = _flat_mat(Color(0.25, 0.18, 0.14))
	root.add_child(mi)


## Simple post-and-rail fence between two points.
func _fence(from: Vector3, to: Vector3) -> void:
	var dir := (to - from)
	var length := dir.length()
	if length < 1.0:
		return
	var count := int(length / 2.5)
	for i in count + 1:
		var post_pos := from + dir * (float(i) / count)
		_box(post_pos + Vector3(0, 0.55, 0), Vector3(0.12, 1.1, 0.12),
			Color(0.3, 0.24, 0.16))
	# One rail along the whole line.
	var mid := (from + to) * 0.5 + Vector3(0, 0.85, 0)
	var rail := _box(mid, Vector3(length, 0.08, 0.06), Color(0.32, 0.26, 0.18), false)
	rail.rotation.y = atan2(-dir.x, -dir.z)
