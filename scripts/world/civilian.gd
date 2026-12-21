class_name Civilian
extends CharacterBody3D
## ============================================================================
## CIVILIAN — non-combat NPC, first contact with the local population.
## ----------------------------------------------------------------------------
## Marta runs the farmstead. Day 1 she is ONLY first contact + intel source +
## a way to spend a ration for trust. Her intimacy gate (see marta.tres) is
## intentionally unreachable today — the framework supports her already, the
## story simply isn't there yet. Future days add: barn loft shelter (rain/
## patrols), her missing husband's story line, prisoner interrogation scenes,
## etc. All future partner NPCs can reuse this script pattern.
##
## NOTE ON META-KNOWLEDGE: "Ask about patrols" writes a persistent meta flag
## (knows_farm_patrol). That's the player's knowledge, not hers — she'll
## answer again next loop, which is fine; the flag will gate FUTURE shortcuts
## (e.g. an unlocked "avoid the road" dialogue option on later days).
## ============================================================================

var _talking := false
var _mesh_root: Node3D


func _ready() -> void:
	add_to_group("civilians")
	add_to_group("interactable")
	collision_layer = 8
	collision_mask = 1
	_build_visuals()


const VISUAL_HEIGHT := 1.66
const MODEL_YAW_OFFSET := PI   # glTF +Z forward -> game -Z forward

func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.6
	col.shape = capsule
	add_child(col)

	_mesh_root = Node3D.new()
	add_child(_mesh_root)

	if not _attach_glb_visual():
		_build_dress_visual()

	var tag := Label3D.new()
	tag.text = "Marta"
	tag.font_size = 40
	tag.pixel_size = 0.004
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position.y = 2.0
	tag.modulate = Color(0.9, 0.8, 0.7)
	add_child(tag)


## BG3-built body if exported, dress fallback otherwise.
func _attach_glb_visual() -> bool:
	var path := "res://assets/characters/%s.glb" % "marta"
	if not ResourceLoader.exists(path):
		return false
	var packed: PackedScene = load(path)
	if packed == null:
		return false
	var visual := packed.instantiate()
	_mesh_root.add_child(visual)
	var aabb := _merged_aabb(visual)
	if aabb.size.y > 0.01:
		var s := VISUAL_HEIGHT / aabb.size.y
		visual.scale = Vector3.ONE * s
		visual.position = Vector3(0.0, -aabb.position.y * s, 0.0)
	visual.rotation.y = MODEL_YAW_OFFSET
	return true


func _merged_aabb(node: Node) -> AABB:
	var total := AABB()
	var first := true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var xform := _mesh_root.global_transform.affine_inverse() * mi.global_transform
			var box: AABB = xform * mi.get_aabb()
			if first:
				total = box
				first = false
			else:
				total = total.merge(box)
		for c in n.get_children():
			stack.append(c)
	return total


func _build_dress_visual() -> void:
	# Long dress: squashed cylinder instead of a second capsule.
	var dress := MeshInstance3D.new()
	var dress_mesh := CylinderMesh.new()
	dress_mesh.top_radius = 0.22
	dress_mesh.bottom_radius = 0.38
	dress_mesh.height = 1.1
	dress.mesh = dress_mesh
	dress.position.y = 0.55
	dress.material_override = _flat_mat(Color(0.3, 0.32, 0.42))
	_mesh_root.add_child(dress)

	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.15
	head_mesh.height = 0.3
	head.mesh = head_mesh
	head.position.y = 1.5
	head.material_override = _flat_mat(Color(0.85, 0.7, 0.58))
	_mesh_root.add_child(head)

	var scarf := MeshInstance3D.new()
	var scarf_mesh := SphereMesh.new()
	scarf_mesh.radius = 0.17
	scarf_mesh.height = 0.2
	scarf.mesh = scarf_mesh
	scarf.position.y = 1.58
	scarf.material_override = _flat_mat(Color(0.45, 0.3, 0.2))
	_mesh_root.add_child(scarf)


func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


## ---------------------------------------------------------------------------
## Interaction / dialogue
## ---------------------------------------------------------------------------

func get_interaction_prompt() -> String:
	return "Talk to Marta"


func interact(_player: Player) -> void:
	if _talking:
		return
	_talking = true

	var options := []

	# Feed her: costs a ration, big trust gain, sets her required flag.
	if GameState.rations > 0 and not Relationships.has_flag("marta", "gave_food"):
		options.append({"label": "Share a ration", "action": _give_ration})

	# Intel: writes a persistent meta flag — knowledge survives the loop.
	if not MetaProfile.has_meta_flag("knows_farm_patrol"):
		options.append({"label": "Ask about enemy patrols", "action": _ask_patrols})
	else:
		options.append({"label": "Ask about the barn loft", "action": _ask_loft})

	options.append({"label": "Leave", "action": func(): pass})

	Events.dialogue_requested.emit({
		"speaker": "Marta",
		"text": "\"You're one of the boys from the ambush, aren't you.\nKeep your voice down — they come through here.\"" if not Relationships.has_flag("marta", "contacted") else "\"Still here, soldier? Sit if you need. Quietly.\"",
		"options": options,
	})


func _give_ration() -> void:
	if GameState.use_ration():
		Relationships.set_flag("marta", "gave_food")
		Relationships.adjust("marta", 25.0, "Marta: \"God keep you, soldier. It's not much here, but it's yours if you need.\"")
	# TODO(adult-content): Marta's Day 3+ arc. Her gate (gave_food +
	# trusted_with_secret, trust 60) is configured in marta.tres; the window
	# check already works through Relationships.check_intimacy_window("marta").
	# Scenes themselves are placeholders like all others.


func _ask_patrols() -> void:
	MetaProfile.set_meta_flag("knows_farm_patrol")
	Events.toast.emit("Marta: \"Six of them march the farm road every evening 'round dusk. Count 'em — there's always six.\"")


func _ask_loft() -> void:
	MetaProfile.set_meta_flag("knows_barn_loft")
	Events.toast.emit("Marta: \"If they come, the loft above the barn. Mind the third step.\"")


## Called by the HUD when dialogue closes (via Events.dialogue_requested flow).
## Kept as a hook so future dialogue chains can track state.
func _notification_what(_what: int) -> void:
	pass
