extends Node3D
## Standalone review scene for the German medic candidate.
## Run scenes/dev/medic_animation_viewer.tscn with F6 from the Godot editor.

const MODEL_PATH := "res://assets/characters/char_german_medic.glb"
const TARGET_HEIGHT := 1.72
const MODEL_YAW_OFFSET := PI

var _model_root: Node3D
var _animation_player: AnimationPlayer
var _animation_names: PackedStringArray = []
var _selector: OptionButton
var _status: Label
var _loop_check: CheckBox

func _ready() -> void:
	_build_stage()
	_build_ui()
	_load_character()

func _build_stage() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.67, 0.76)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	key.light_energy = 1.35
	key.shadow_enabled = true
	add_child(key)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18.0, 145.0, 0.0)
	fill.light_energy = 0.55
	fill.shadow_enabled = false
	add_child(fill)

	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12.0, 12.0)
	ground.mesh = plane
	var ground_mat := StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.19, 0.205, 0.22)
	ground_mat.roughness = 0.92
	ground.material_override = ground_mat
	ground.position.y = -0.015
	add_child(ground)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.25, 4.1)
	camera.current = true
	camera.fov = 38.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.88, 0.0), Vector3.UP)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(390, 0)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	var heading := Label.new()
	heading.text = "GERMAN MEDIC — ANIMATION REVIEW"
	heading.add_theme_font_size_override("font_size", 18)
	column.add_child(heading)

	var hint := Label.new()
	hint.text = "Select a clip, then use Play / Pause or Restart. Number keys 1–9 select clips."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)

	_selector = OptionButton.new()
	_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selector.item_selected.connect(_on_animation_selected)
	column.add_child(_selector)

	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	var play_button := Button.new()
	play_button.text = "Play"
	play_button.pressed.connect(_play_selected)
	buttons.add_child(play_button)
	var pause_button := Button.new()
	pause_button.text = "Pause"
	pause_button.pressed.connect(func():
		if _animation_player:
			_animation_player.pause()
			_update_status("Paused")
	)
	buttons.add_child(pause_button)
	var restart_button := Button.new()
	restart_button.text = "Restart"
	restart_button.pressed.connect(_restart_selected)
	buttons.add_child(restart_button)
	_loop_check = CheckBox.new()
	_loop_check.text = "Loop"
	_loop_check.button_pressed = true
	_loop_check.toggled.connect(_on_loop_toggled)
	column.add_child(_loop_check)

	_status = Label.new()
	_status.text = "Loading character…"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)

	var footer := Label.new()
	footer.text = "Esc: close preview   |   F6: run this scene from the editor"
	footer.add_theme_font_size_override("font_size", 11)
	column.add_child(footer)

func _load_character() -> void:
	var packed := load(MODEL_PATH) as PackedScene
	if packed == null:
		_update_status("ERROR: Could not load " + MODEL_PATH)
		return
	_model_root = Node3D.new()
	add_child(_model_root)
	var instance := packed.instantiate()
	_model_root.add_child(instance)
	_model_root.rotation.y = MODEL_YAW_OFFSET
	_fit_model(instance)
	_animation_player = _find_animation_player(instance)
	if _animation_player == null:
		_update_status("ERROR: No AnimationPlayer found in the imported GLB.")
		return
	_animation_names = _animation_player.get_animation_list()
	_animation_names.sort()
	for i in _animation_names.size():
		_selector.add_item(_animation_names[i], i)
	if _animation_names.is_empty():
		_update_status("ERROR: The imported GLB contains no animation clips.")
		return
	_selector.select(0)
	_loop_check.set_pressed_no_signal(_animation_names[0].ends_with("_loop"))
	_apply_loop_setting(_animation_names[0])
	_animation_player.play(_animation_names[0])
	_update_status("Loaded %d clips. Current: %s" % [_animation_names.size(), _animation_names[0]])

func _fit_model(instance: Node3D) -> void:
	var bounds := _merged_aabb(instance)
	if bounds.size.y > 0.001:
		var factor := TARGET_HEIGHT / bounds.size.y
		instance.scale = Vector3.ONE * factor
		instance.position.y = -bounds.position.y * factor

func _merged_aabb(node: Node) -> AABB:
	var total := AABB()
	var first := true
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var current: Node = stack.pop_back()
		if current is MeshInstance3D:
			var mesh_instance := current as MeshInstance3D
			var box := mesh_instance.get_aabb()
			var transform := instance_transform_to_root(mesh_instance)
			box = transform * box
			if first:
				total = box
				first = false
			else:
				total = total.merge(box)
		for child in current.get_children():
			stack.append(child)
	return total

func instance_transform_to_root(mesh_instance: MeshInstance3D) -> Transform3D:
	return _model_root.global_transform.affine_inverse() * mesh_instance.global_transform

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _on_animation_selected(index: int) -> void:
	if index < 0 or index >= _animation_names.size():
		return
	_loop_check.set_pressed_no_signal(_animation_names[index].ends_with("_loop"))
	_apply_loop_setting(_animation_names[index])
	_play_selected()

func _play_selected() -> void:
	if _animation_player == null or _selector.item_count == 0:
		return
	var clip := _selector.get_item_text(_selector.selected)
	_apply_loop_setting(clip)
	_animation_player.play(clip)
	_update_status("Playing: " + clip)

func _restart_selected() -> void:
	_play_selected()
	if _animation_player:
		_animation_player.seek(0.0, true)

func _on_loop_toggled(_enabled: bool) -> void:
	if _selector and _selector.item_count > 0:
		_apply_loop_setting(_selector.get_item_text(_selector.selected))

func _apply_loop_setting(clip: String) -> void:
	if _animation_player == null:
		return
	var animation := _animation_player.get_animation(clip)
	if animation == null:
		return
	animation.loop_mode = Animation.LOOP_LINEAR if _loop_check.button_pressed else Animation.LOOP_NONE

func _update_status(message: String) -> void:
	if _status:
		_status.text = message

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		if key >= KEY_1 and key <= KEY_9:
			var index := key - KEY_1
			if index < _selector.item_count:
				_selector.select(index)
				_on_animation_selected(index)
