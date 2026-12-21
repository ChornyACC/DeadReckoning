class_name LootCrate
extends StaticBody3D
## ============================================================================
## LOOT CRATE — scavengeable container (ammo / medkits / rations).
## ----------------------------------------------------------------------------
## Teaches the looting meta-skill: search time scales with MetaProfile
## multiplier, and every successful search grants XP. 3 crates = objective.
## The loot table is trivial for now; expand by adding entries to _grant().
## ============================================================================

@export var loot_type := "ammo"   # "ammo" | "medkit" | "rations"

var looted := false
var _searching := false

var _mesh: MeshInstance3D
var _label: Label3D


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 16
	collision_mask = 0
	_build_visuals()


func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.1, 0.9, 0.8)
	col.shape = shape
	add_child(col)

	# Generated prop visual when available (ammo/wood crate per loot type);
	# greybox box fallback otherwise.
	var prop_name := "crate_ammo" if loot_type == "ammo" else "crate_wood"
	var prop := _level_glb(prop_name)
	if prop != null:
		prop.position.y = 0.0
		add_child(prop)
		_mesh = null
	else:
		_mesh = MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.0, 0.8, 0.7)
		_mesh.mesh = box
		_mesh.position.y = 0.4
		_mesh.material_override = _flat_mat(_color_for_type())
		add_child(_mesh)

	_label = Label3D.new()
	_label.text = _display_name()
	_label.font_size = 40
	_label.pixel_size = 0.004
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = 1.25
	_label.modulate = _color_for_type().lightened(0.4)
	add_child(_label)


## LevelBuilder's GLB helper lives on the builder instance; crates are built
## by the builder, so we resolve the same asset path directly here.
func _level_glb(name: String) -> Node3D:
	var path := "res://assets/props/%s.glb" % name
	if not ResourceLoader.exists(path):
		return null
	var packed: PackedScene = load(path)
	return packed.instantiate() if packed else null


func _color_for_type() -> Color:
	match loot_type:
		"ammo": return Color(0.4, 0.42, 0.3)
		"medkit": return Color(0.8, 0.75, 0.7)
		"rations": return Color(0.6, 0.5, 0.35)
	return Color(0.4, 0.42, 0.3)


func _display_name() -> String:
	match loot_type:
		"ammo": return "AMMO CRATE"
		"medkit": return "MEDICAL CRATE"
		"rations": return "SUPPLY CRATE"
	return "CRATE"


func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


## ---------------------------------------------------------------------------
## Interaction
## ---------------------------------------------------------------------------

func get_interaction_prompt() -> String:
	return "" if looted else "Search %s" % _display_name()


func interact(_player: Player) -> void:
	if looted or _searching:
		return
	_searching = true
	Events.toast.emit("Searching...")
	## Looting meta-skill: faster hands every level.
	var t := 3.0 * MetaProfile.loot_time_multiplier()
	await get_tree().create_timer(t).timeout
	_searching = false
	if looted:
		return  # another loop stole it mid-search (safety)
	looted = true
	_grant()

	# Visual feedback: dim the crate (GLB props just lose their label color).
	if _mesh != null:
		_mesh.material_override = _flat_mat(Color(0.15, 0.15, 0.15))
	_label.modulate = Color(0.4, 0.4, 0.4)

	MetaProfile.add_skill_xp("looting", 30)
	GameState.crates_looted += 1
	Events.crate_looted.emit(GameState.crates_looted)
	if GameState.crates_looted >= 3:
		GameState.complete_objective("scavenge")


func _grant() -> void:
	match loot_type:
		"ammo":
			GameState.add_ammo(24)
			Events.toast.emit("Found 24 rifle rounds.")
		"medkit":
			GameState.add_medkit()
			Events.toast.emit("Found a medkit.")
		"rations":
			GameState.add_rations(2)
			Events.toast.emit("Found rations.")
	# TODO: add more loot tables (weapons, intel notes that set meta flags).
