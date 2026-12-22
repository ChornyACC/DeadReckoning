class_name DebugMenu
extends CanvasLayer
## Developer cheat menu (F1). Test-only; never part of the shipped game.

const TELEPORTS := {
	"Start": Vector3(14.0, 0.5, -12.0),
	"Medic": Vector3(8.0, 0.5, -5.0),
	"Road": Vector3(0.0, 0.5, -12.0),
	"Farm": Vector3(-36.0, 0.5, -36.0),
	"Checkpoint": Vector3(2.0, 0.5, 33.0),
	"Passage": Vector3(20.0, 0.5, 28.0),
	"Facility": Vector3(18.0, 0.5, 56.0),
}
const HOURS := [5.0, 6.0, 6.4, 6.5, 12.0, 23.9]
const SPEEDS := [1.0, 5.0, 20.0]

var _panel: PanelContainer
var _info: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	_panel.offset_left = -300.0
	_panel.offset_right = -10.0
	_panel.offset_top = 10.0
	var box := VBoxContainer.new()
	_panel.add_child(box)
	box.add_child(_label("DEBUG MENU (F1 to close)"))
	_info = _label("")
	box.add_child(_info)

	box.add_child(_label("Set time"))
	var hours := _row(box)
	for hour: float in HOURS:
		hours.add_child(_button("%02d:%02d" % [int(hour), int((hour - int(hour)) * 60.0)], func() -> void: TimeManager.set_hour(hour)))
	box.add_child(_label("Time speed"))
	var speeds := _row(box)
	for speed: float in SPEEDS:
		speeds.add_child(_button("x%d" % int(speed), func() -> void: TimeManager.time_scale = speed))
	box.add_child(_label("Teleport"))
	var spots := _row(box)
	for spot: String in TELEPORTS:
		spots.add_child(_button(spot, _teleport.bind(TELEPORTS[spot])))

	box.add_child(_label("Knowledge / loop"))
	box.add_child(_button("Learn all knowledge", _learn_all))
	box.add_child(_button("Toggle god mode (patrol can't kill)", _toggle_god))
	box.add_child(_button("Reset loop (K)", func() -> void: LoopManager.request_reset("manual")))
	box.add_child(_button("Wipe journal (F9)", func() -> void: MetaProfile.wipe(); LoopManager.request_reset("wipe")))
	add_child(_panel)

func _process(_delta: float) -> void:
	if _panel.visible:
		_info.text = "Loop %d  %s  x%d  god=%s" % [MetaProfile.loop_index, TimeManager.clock_string(), int(TimeManager.time_scale), GameState.god_mode]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		_panel.visible = not _panel.visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _panel.visible else Input.MOUSE_MODE_CAPTURED

func _teleport(pos: Vector3) -> void:
	var player := get_tree().current_scene.get_node_or_null("Player") as Player
	if player != null:
		player.global_position = pos
		player.velocity = Vector3.ZERO

func _learn_all() -> void:
	for id: String in KnowledgeCatalog.ENTRIES:
		MetaProfile.learn(id)

func _toggle_god() -> void:
	GameState.god_mode = not GameState.god_mode

func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	return label

func _row(parent: Control) -> HFlowContainer:
	var row := HFlowContainer.new()
	parent.add_child(row)
	return row

func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button
