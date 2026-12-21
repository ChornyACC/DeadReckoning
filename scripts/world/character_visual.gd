class_name CharacterVisual
extends RefCounted
## Loads a character GLB, scales it to a target height, stands it on the origin and
## returns its AnimationPlayer (or null if the model or player is missing).

const MEDIC_MODEL := "res://assets/characters/char_german_medic.glb"
const HELMET_SCALE := 0.8

## Faces the model toward +Z (the GLB's forward axis is flipped relative to Godot's).
static func attach(parent: Node3D, path: String, height: float = 1.72) -> AnimationPlayer:
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("Could not load character model: %s" % path)
		return null
	var holder := Node3D.new()
	holder.rotation.y = PI
	parent.add_child(holder)
	var instance := packed.instantiate() as Node3D
	holder.add_child(instance)
	var bounds := _merged_aabb(holder, instance)
	if bounds.size.y > 0.001:
		var factor: float = height / bounds.size.y
		instance.scale = Vector3.ONE * factor
		instance.position.y = -bounds.position.y * factor
	var helmet := instance.find_child("Helmet_Stahlhelm", true, false) as MeshInstance3D
	if helmet != null and helmet.mesh != null:
		var box := helmet.mesh.get_aabb()
		var pivot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
		_shrink_meshes(instance, "Helmet_", pivot, HELMET_SCALE)
		_shrink_meshes(instance, "Decal_Helmet", pivot, HELMET_SCALE)
	return _find_animation_player(instance)

## Rescales vertices of meshes whose name starts with `prefix` around a shared pivot
## (the helmet rim), so the helmet and its decals stay seated on the head.
static func _shrink_meshes(node: Node, prefix: String, pivot: Vector3, factor: float) -> void:
	if node is MeshInstance3D and node.name.begins_with(prefix):
		var mesh_instance := node as MeshInstance3D
		var source := mesh_instance.mesh as ArrayMesh
		if source != null:
			var shrunk := ArrayMesh.new()
			for surface in source.get_surface_count():
				var arrays := source.surface_get_arrays(surface)
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				for i in vertices.size():
					vertices[i] = pivot + (vertices[i] - pivot) * factor
				arrays[Mesh.ARRAY_VERTEX] = vertices
				shrunk.add_surface_from_arrays(source.surface_get_primitive_type(surface), arrays)
				shrunk.surface_set_material(surface, source.surface_get_material(surface))
			mesh_instance.mesh = shrunk
	for child in node.get_children():
		_shrink_meshes(child, prefix, pivot, factor)

## Plays the first clip whose name starts with `prefix`, looping it.
static func play_looping(player: AnimationPlayer, prefix: String) -> void:
	if player == null:
		return
	for clip: String in player.get_animation_list():
		if clip.begins_with(prefix):
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			player.play(clip)
			return
	push_warning("No animation starting with '%s'" % prefix)

static func _merged_aabb(root: Node3D, node: Node) -> AABB:
	var total := AABB()
	var first := true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var current: Node = stack.pop_back()
		if current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			var box: AABB = root.global_transform.affine_inverse() * mesh_instance.global_transform * mesh_instance.get_aabb()
			total = box if first else total.merge(box)
			first = false
		stack.append_array(current.get_children())
	return total

static func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null
