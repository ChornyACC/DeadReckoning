class_name GameHUD
extends CanvasLayer
## Clock, loop counter, interaction prompt, notifications and the knowledge journal (J).

var _clock: Label
var _prompt: Label
var _notice_panel: PanelContainer
var _notice: Label
var _journal: PanelContainer
var _journal_text: Label
var _keypad: PanelContainer
var _keypad_input: LineEdit
var _keypad_door: Node
var _notice_timer: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_clock = _make_label(Vector2(16, 12), 20)
	var cross := _make_label(Vector2(0, 0), 24)
	cross.text = "+"
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt = _make_label(Vector2(0, 0), 20)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.position.y += 40

	_notice_panel = PanelContainer.new()
	_notice_panel.visible = false
	_notice_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_notice_panel.offset_left = 60.0
	_notice_panel.offset_right = -60.0
	_notice_panel.offset_top = -30.0
	_notice_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_notice_panel.offset_bottom = -30.0
	_notice = Label.new()
	_notice.add_theme_font_size_override("font_size", 20)
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD
	_notice.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_notice_panel.add_child(_notice)
	add_child(_notice_panel)

	_journal = PanelContainer.new()
	_journal.visible = false
	_journal.custom_minimum_size = Vector2(560, 320)
	_journal.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_journal_text = Label.new()
	_journal_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_journal.add_child(_journal_text)
	add_child(_journal)

	_keypad = PanelContainer.new()
	_keypad.visible = false
	_keypad.custom_minimum_size = Vector2(320, 110)
	_keypad.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	var keypad_box := VBoxContainer.new()
	var keypad_title := Label.new()
	keypad_title.text = "Enter the four-digit code (Enter = confirm, Esc = cancel)"
	keypad_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	_keypad_input = LineEdit.new()
	_keypad_input.max_length = 4
	_keypad_input.text_submitted.connect(_submit_keypad)
	keypad_box.add_child(keypad_title)
	keypad_box.add_child(_keypad_input)
	_keypad.add_child(keypad_box)
	add_child(_keypad)
	Events.code_entry_requested.connect(open_keypad)

	Events.prompt_changed.connect(func(text: String) -> void: _prompt.text = text)
	Events.notify.connect(_show_notice)
	Events.knowledge_learned.connect(func(id: String) -> void:
		_show_notice("Learned: %s" % KnowledgeCatalog.title_of(id))
		_refresh_journal())
	_refresh_journal()

func _make_label(pos: Vector2, size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	return label

func _process(delta: float) -> void:
	_clock.text = "Loop %d   %s" % [MetaProfile.loop_index, TimeManager.clock_string()]
	if _notice_timer > 0.0:
		_notice_timer -= delta
		if _notice_timer <= 0.0:
			_notice.text = ""
			_notice_panel.visible = false

func _input(event: InputEvent) -> void:
	if _keypad.visible and event.is_action_pressed("pause"):
		close_keypad()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_journal"):
		_journal.visible = not _journal.visible

func open_keypad(door: Node) -> void:
	_keypad_door = door
	_keypad_input.text = ""
	_keypad.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_keypad_input.grab_focus()

func close_keypad() -> void:
	_keypad.visible = false
	_keypad_door = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _submit_keypad(text: String) -> void:
	var door := _keypad_door
	close_keypad()
	if door != null:
		door.try_code(text)

func _show_notice(text: String) -> void:
	_notice.text = text if _notice_timer <= 0.0 else _notice.text + "\n" + text
	_notice_panel.visible = true
	_notice_timer = 6.0

func _refresh_journal() -> void:
	var lines: PackedStringArray = ["JOURNAL (J to close)", ""]
	var ids: Array = MetaProfile.known_ids()
	if ids.is_empty():
		lines.append("Nothing learned yet.")
	for id: Variant in ids:
		lines.append("- %s: %s" % [KnowledgeCatalog.title_of(String(id)), KnowledgeCatalog.text_of(String(id))])
	_journal_text.text = "\n".join(lines)
