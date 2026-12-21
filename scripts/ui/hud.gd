class_name GameHUD
extends CanvasLayer
## ============================================================================
## GAME HUD — every 2D interface, built in code (greybox convention).
## ----------------------------------------------------------------------------
## Panels:
##   * status readouts   health / ammo / supplies / clock / loop counter
##   * crosshair + interaction prompt + toast feed
##   * objectives panel  (Tab)
##   * dialogue box      (signal-driven: Events.dialogue_requested)
##   * pause menu        (Esc: resume / MANUAL LOOP RESET / quit)
##   * death fade        ("You died — Day 1 begins again")
##   * intimacy panel    (placeholder for sex scenes; pauses the tree)
##
## The HUD never talks to gameplay nodes directly — it only listens to Events
## and queries autoload state for refreshes. That keeps UI replacable.
## ============================================================================

const ACCENT := Color(0.85, 0.78, 0.55)
const PANEL_BG := Color(0.05, 0.06, 0.05, 0.85)

var _health_bar: ProgressBar
var _ammo_label: Label
var _supplies_label: Label
var _day_label: Label
var _clock_label: Label
var _prompt_label: Label
var _toast_box: VBoxContainer
var _objectives_panel: PanelContainer
var _objectives_list: VBoxContainer
var _dialogue_panel: PanelContainer
var _dialogue_speaker: Label
var _dialogue_text: Label
var _dialogue_buttons: HBoxContainer
var _intimacy_panel: PanelContainer
var _intimacy_title: Label
var _intimacy_text: Label
var _pause_panel: PanelContainer
var _stats_panel: PanelContainer
var _stats_list: VBoxContainer
var _stats_refresh_acc := 0.0
var _cheats_panel: PanelContainer
var _hitmarker: Label
var _vignette: ColorRect
var _fade_rect: ColorRect
var _fade_label: Label
var _intimacy_id := ""
var _paused := false


func _ready() -> void:
	# Survive pause (Esc) and the death beat.
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("hud")  # player queries is_ui_open() for mouse ownership
	_build_status()
	_build_toasts()
	_build_objectives()
	_build_dialogue()
	_build_intimacy()
	_build_pause()
	_build_stats()
	_build_cheats()
	_build_overlays()
	_connect_events()
	_refresh_static()


func _process(delta: float) -> void:
	## Stats panel refreshes itself while open so trust/HP changes are live.
	if _stats_panel.visible:
		_stats_refresh_acc += delta
		if _stats_refresh_acc >= 0.4:
			_stats_refresh_acc = 0.0
			_rebuild_stats()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# Esc closes the cheat console first if it's open, else pauses.
		if _cheats_panel.visible:
			_cheats_panel.visible = false
			_set_mouse_visible(false)
		else:
			_toggle_pause()
	elif event.is_action_pressed("toggle_objectives") and not _paused:
		_objectives_panel.visible = not _objectives_panel.visible
		if _objectives_panel.visible:
			_rebuild_objectives()
	elif event.is_action_pressed("toggle_stats") and not _paused:
		_stats_panel.visible = not _stats_panel.visible
		if _stats_panel.visible:
			_rebuild_stats()
	elif event.is_action_pressed("toggle_cheats"):
		_cheats_panel.visible = not _cheats_panel.visible
		_set_mouse_visible(_cheats_panel.visible)


## ---------------------------------------------------------------------------
## Construction
## ---------------------------------------------------------------------------

func _label(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


func _build_status() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Crosshair dot
	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.85)
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -2
	dot.offset_top = -2
	dot.offset_right = 2
	dot.offset_bottom = 2
	root.add_child(dot)

	# Top-left: day/loop + clock
	var top_left := VBoxContainer.new()
	top_left.position = Vector2(16, 12)
	root.add_child(top_left)
	_day_label = _label("DAY 1 — LOOP 1", 22, ACCENT)
	_clock_label = _label("05:00 — Dawn", 16, Color(0.9, 0.9, 0.9))
	top_left.add_child(_day_label)
	top_left.add_child(_clock_label)

	# Top-right: health bar + ammo + supplies
	var top_right := VBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.offset_left = -256
	top_right.offset_top = 12
	root.add_child(top_right)

	var bar_bg := ColorRect.new()
	bar_bg.color = Color(0, 0, 0, 0.6)
	bar_bg.custom_minimum_size = Vector2(240, 20)
	top_right.add_child(bar_bg)

	_health_bar = ProgressBar.new()
	_health_bar.min_value = 0
	_health_bar.max_value = 100
	_health_bar.value = 100
	_health_bar.show_percentage = false
	_health_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_health_bar.add_theme_stylebox_override("background", _stylebox(Color(0.1, 0.08, 0.08)))
	_health_bar.add_theme_stylebox_override("fill", _stylebox(Color(0.75, 0.2, 0.15)))
	bar_bg.add_child(_health_bar)

	_ammo_label = _label("8 / 40", 18)
	_supplies_label = _label("Medkits: 1   Rations: 2", 14, Color(0.85, 0.85, 0.85))
	top_right.add_child(_ammo_label)
	top_right.add_child(_supplies_label)

	# Bottom-left: controls reminder
	var hints := _label("E interact · G follow · H hold · F medkit · R reload · Tab objectives · Esc menu · K reset loop", 13, Color(0.8, 0.8, 0.8, 0.8))
	hints.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hints.offset_left = 16
	hints.offset_top = -28
	hints.offset_right = 1200
	hints.offset_bottom = -8
	root.add_child(hints)

	# Interaction prompt, centered under the crosshair.
	_prompt_label = _label("", 18, ACCENT)
	_prompt_label.set_anchors_preset(Control.PRESET_CENTER)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.offset_left = -160
	_prompt_label.offset_right = 160
	_prompt_label.offset_top = 40
	_prompt_label.offset_bottom = 64
	root.add_child(_prompt_label)

	# Hitmarker: a quick white X flash over the crosshair when the player's
	# rifle connects (feedback for the hitscan, which has no projectiles).
	_hitmarker = _label("X", 22, Color(1, 1, 1, 0.95))
	_hitmarker.set_anchors_preset(Control.PRESET_CENTER)
	_hitmarker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hitmarker.offset_left = -12
	_hitmarker.offset_right = 12
	_hitmarker.offset_top = -34
	_hitmarker.offset_bottom = -10
	_hitmarker.visible = false
	root.add_child(_hitmarker)


func _stylebox(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	return sb


func _build_toasts() -> void:
	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(anchor)

	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_box.offset_left = -320
	_toast_box.offset_right = 320
	_toast_box.offset_top = -190
	_toast_box.offset_bottom = -20
	_toast_box.alignment = BoxContainer.ALIGNMENT_END
	_toast_box.add_theme_constant_override("separation", 4)
	anchor.add_child(_toast_box)


func _build_objectives() -> void:
	_objectives_panel = PanelContainer.new()
	_objectives_panel.add_theme_stylebox_override("panel", _stylebox(PANEL_BG))
	_objectives_panel.position = Vector2(16, 80)
	add_child(_objectives_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 10)
	_objectives_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	margin.add_child(vbox)
	vbox.add_child(_label("DAY 1 OBJECTIVES", 16, ACCENT))
	_objectives_list = VBoxContainer.new()
	vbox.add_child(_objectives_list)

	_objectives_panel.visible = false
	_rebuild_objectives()


func _build_dialogue() -> void:
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.add_theme_stylebox_override("panel", _stylebox(PANEL_BG))
	_dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialogue_panel.offset_left = -380
	_dialogue_panel.offset_right = 380
	_dialogue_panel.offset_top = -260
	_dialogue_panel.offset_bottom = -60
	add_child(_dialogue_panel)

	var margin := MarginContainer.new()
	for m in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(m, 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 12)
	_dialogue_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	_dialogue_speaker = _label("", 18, ACCENT)
	_dialogue_text = _label("", 16)
	_dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_buttons = HBoxContainer.new()
	_dialogue_buttons.add_theme_constant_override("separation", 10)
	vbox.add_child(_dialogue_speaker)
	vbox.add_child(_dialogue_text)
	vbox.add_child(_dialogue_buttons)

	_dialogue_panel.visible = false


func _build_intimacy() -> void:
	## Full-screen placeholder for intimate scenes. TODO(adult-content):
	## replace with per-character scene files once written; the gating lives
	## in RelationshipManager and is already fully functional.
	_intimacy_panel = PanelContainer.new()
	_intimacy_panel.add_theme_stylebox_override("panel", _stylebox(Color(0.03, 0.02, 0.02, 0.97)))
	_intimacy_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_intimacy_panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 16)
	_intimacy_panel.add_child(vbox)

	var center := CenterContainer.new()
	vbox.add_child(center)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 14)
	inner.custom_minimum_size = Vector2(560, 0)
	center.add_child(inner)

	_intimacy_title = _label("", 26, ACCENT)
	_intimacy_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intimacy_text = _label("", 16)
	_intimacy_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intimacy_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(_intimacy_title)
	inner.add_child(_intimacy_text)

	var note := _label("PLACEHOLDER — scene content TODO (gates & relationship state are live)", 13, Color(0.9, 0.6, 0.5))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(note)

	var continue_btn := Button.new()
	continue_btn.text = "Continue"
	continue_btn.pressed.connect(_close_intimacy)
	var btn_center := CenterContainer.new()
	btn_center.add_child(continue_btn)
	inner.add_child(btn_center)

	_intimacy_panel.visible = false


## ---------------------------------------------------------------------------
## STATS PANEL (C) — full transparency for testing: player status, skills,
## and per-comrade relationship state including EXACTLY what each intimacy
## gate is missing. Refreshes live while open.
## ---------------------------------------------------------------------------

func _build_stats() -> void:
	_stats_panel = PanelContainer.new()
	_stats_panel.add_theme_stylebox_override("panel", _stylebox(PANEL_BG))
	_stats_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_stats_panel.offset_right = 470
	_stats_panel.offset_top = 10
	_stats_panel.offset_bottom = -10
	_stats_panel.offset_left = 10
	add_child(_stats_panel)

	var margin := MarginContainer.new()
	for m in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(m, 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_stats_panel.add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	_stats_list = VBoxContainer.new()
	_stats_list.custom_minimum_size = Vector2(430, 0)
	_stats_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_stats_list)

	var close_hint := _label("C — close", 12, Color(0.7, 0.7, 0.7, 0.8))
	close_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_stats_panel.add_child(close_hint)

	_stats_panel.visible = false


func _rebuild_stats() -> void:
	for child in _stats_list.get_children():
		child.queue_free()

	# --- Player ------------------------------------------------------------
	_stats_list.add_child(_label("YOU", 18, ACCENT))
	_stats_list.add_child(_label(
		"Health %d/%d   Ammo %d/%d   Medkits %d   Rations %d" % [
			int(_player_health()), int(Player.MAX_HEALTH),
			_player_mag(), GameState.ammo_reserve,
			GameState.medkits, GameState.rations], 13))
	_stats_list.add_child(_label("Loop %d — %s" % [
		LoopManager.display_loop_number(), TimeManager.clock_string()], 12,
		Color(0.75, 0.75, 0.75)))

	_stats_list.add_child(_label(" ", 6))
	_stats_list.add_child(_label("META-SKILLS (persist across loops)", 15, ACCENT))
	for skill_id in MetaProfile.SKILLS:
		_stats_list.add_child(_label(
			"%s  —  Lv %d/5  (%d%% to next)" % [
				MetaProfile.SKILLS[skill_id],
				MetaProfile.skill_level(skill_id),
				int(MetaProfile.skill_progress(skill_id) * 100.0)], 12))

	# --- Comrades ------------------------------------------------------------
	_stats_list.add_child(_label(" ", 6))
	_stats_list.add_child(_label("SQUAD & CONTACTS", 18, ACCENT))
	for id in Relationships.CHARACTER_IDS:
		_rebuild_stats_character(id)

	_stats_list.add_child(_label(" ", 6))
	_stats_list.add_child(_label("INTEL (persists across loops)", 15, ACCENT))
	var intel: Array[String] = []
	for flag in MetaProfile.meta_flags:
		if MetaProfile.has_meta_flag(flag):
			intel.append(flag.replace("knows_", "").replace("_", " "))
	if intel.is_empty():
		intel.append("none yet — talk to Marta")
	_stats_list.add_child(_label(", ".join(intel), 12, Color(0.85, 0.85, 0.7)))


func _rebuild_stats_character(id: String) -> void:
	var data := Relationships.get_data(id)
	var s := Relationships.get_state(id)
	if data == null or s == null:
		return

	# Live node state (squad members only).
	var state_txt := ""
	var hp := -1
	for m in get_tree().get_nodes_in_group("squad"):
		if m.data.id == id:
			hp = int(m.health)
			match m.state:
				m.State.FOLLOW: state_txt = "following you"
				m.State.WAIT: state_txt = "waiting"
				m.State.WOUNDED: state_txt = "WOUNDED — needs bandaging"
				m.State.DEAD: state_txt = "K.I.A. (back next loop)"

	var head := "%s — %s" % [data.display_name, data.role]
	_stats_list.add_child(_label(head, 14, Color(0.95, 0.92, 0.8)))
	if state_txt != "":
		_stats_list.add_child(_label("   Status: %s · HP %d" % [state_txt, hp], 12))
	var trust_line := "   Trust %d / %d needed · Fear %d · Attraction %d" % [
		int(s.trust), int(data.trust_for_intimacy), int(s.fear), int(s.attraction)]
	_stats_list.add_child(_label(trust_line, 12))

	# Intimacy gate, spelled out exactly.
	if Relationships.check_intimacy_window(id)["allowed"]:
		_stats_list.add_child(_label(
			"   Intimacy window: OPEN — talk to them at the fire tonight",
			12, Color(0.65, 0.9, 0.65)))
	else:
		var missing: Array[String] = []
		if s.trust < data.trust_for_intimacy:
			missing.append("trust %d more" % int(data.trust_for_intimacy - s.trust))
		for flag in data.required_flags:
			if not s.flags.get(flag, false):
				missing.append(flag.replace("_", " "))
		if not GameState.has_flag("camp_established"):
			missing.append("a camp")
		if not TimeManager.is_night():
			missing.append("nightfall")
		var txt: String = ", ".join(missing)
		_stats_list.add_child(_label("   Window locked — needs: %s" % txt,
			12, Color(0.9, 0.72, 0.6)))


func _player_health() -> float:
	var p := _get_player()
	return p.health if p else 0.0


func _player_mag() -> int:
	var p := _get_player()
	return p.mag_ammo if p else 0


func _get_player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


## ---------------------------------------------------------------------------
## CHEAT CONSOLE (backtick `) — dev-only testing tools, never shipped.
## Opening it frees the mouse; the game keeps running underneath.
## ---------------------------------------------------------------------------

func _build_cheats() -> void:
	_cheats_panel = PanelContainer.new()
	_cheats_panel.add_theme_stylebox_override("panel", _stylebox(Color(0.02, 0.02, 0.03, 0.92)))
	_cheats_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_cheats_panel.offset_left = -480
	_cheats_panel.offset_top = 10
	_cheats_panel.offset_bottom = -10
	_cheats_panel.offset_right = -10
	add_child(_cheats_panel)

	var margin := MarginContainer.new()
	for m in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(m, 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_cheats_panel.add_child(margin)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(440, 0)
	vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(vbox)

	vbox.add_child(_label("CHEATS (dev)", 20, ACCENT))
	vbox.add_child(_label("O or Esc — close console", 12, Color(0.7, 0.7, 0.7, 0.8)))

	_cheat_section(vbox, "Time")
	_cheat_button(vbox, "Dawn (06:00)", func(): _cheat_time(6.0))
	_cheat_button(vbox, "Noon (12:00)", func(): _cheat_time(12.0))
	_cheat_button(vbox, "Dusk (18:30)", func(): _cheat_time(18.5))
	_cheat_button(vbox, "Night (21:00)", func(): _cheat_time(21.0))

	_cheat_section(vbox, "Supplies & player")
	_cheat_button(vbox, "+100 ammo", func():
		GameState.add_ammo(100)
		Events.toast.emit("CHEAT: +100 rounds."))
	_cheat_button(vbox, "+5 medkits, +5 rations", func():
		GameState.add_medkit(5)
		GameState.add_rations(5)
		Events.toast.emit("CHEAT: supplies granted."))
	_cheat_button(vbox, "Heal player", _cheat_heal_player)
	_cheat_button(vbox, "Toggle god mode", _cheat_god_mode)

	_cheat_section(vbox, "Squad")
	_cheat_button(vbox, "Heal all squad", _cheat_heal_squad)
	_cheat_button(vbox, "Teleport squad to me", _cheat_squad_to_me)

	_cheat_section(vbox, "Relationships")
	_cheat_button(vbox, "+25 trust (everyone)", func(): _cheat_trust(25.0))
	_cheat_button(vbox, "Trust → 90 (everyone)", func(): _cheat_set_trust(90.0))
	_cheat_button(vbox, "Grant ALL intimacy flags", _cheat_grant_flags)

	_cheat_section(vbox, "World / meta")
	_cheat_button(vbox, "Establish camp now", _cheat_establish_camp)
	_cheat_button(vbox, "Kill all enemies", _cheat_kill_enemies)
	_cheat_button(vbox, "+100 XP to all skills", _cheat_skill_xp)
	_cheat_button(vbox, "Wipe meta profile", func(): MetaProfile.wipe())
	_cheat_button(vbox, "Manual loop reset", func(): LoopManager.manual_reset())

	_cheats_panel.visible = false


func _cheat_section(parent: VBoxContainer, title: String) -> void:
	parent.add_child(_label(title, 15, ACCENT))


func _cheat_button(parent: VBoxContainer, text: String, action: Callable) -> void:
	var btn := Button.new()
	btn.text = text
	btn.pressed.connect(action)
	parent.add_child(btn)


func _cheat_time(hour: float) -> void:
	TimeManager.hour = hour
	Events.toast.emit("CHEAT: time set to %s." % TimeManager.clock_string())


func _cheat_heal_player() -> void:
	var p := _get_player()
	if p:
		p.health = p.MAX_HEALTH
		Events.player_health_changed.emit(p.health, p.MAX_HEALTH)
	Events.toast.emit("CHEAT: player healed.")


func _cheat_god_mode() -> void:
	var p := _get_player()
	if p:
		p.god_mode = not p.god_mode
		Events.toast.emit("CHEAT: god mode %s." % ("ON" if p.god_mode else "OFF"))


func _cheat_heal_squad() -> void:
	for m in get_tree().get_nodes_in_group("squad"):
		if m.state == m.State.WOUNDED:
			m.healed_by_player()
		elif m.state != m.State.DEAD:
			m.health = m.MAX_HEALTH
	Events.toast.emit("CHEAT: squad patched up.")


func _cheat_squad_to_me() -> void:
	var p := _get_player()
	if p == null:
		return
	var i := 0
	for m in get_tree().get_nodes_in_group("squad"):
		if m.state != m.State.DEAD:
			m.global_position = p.global_position + Vector3(i * 0.6, 0.2, 1.5 + i * 0.6)
			i += 1
	Events.toast.emit("CHEAT: squad gathered on you.")


func _cheat_trust(amount: float) -> void:
	for id in Relationships.CHARACTER_IDS:
		Relationships.adjust(id, amount)
	Events.toast.emit("CHEAT: +%.0f trust for everyone." % amount)


func _cheat_set_trust(value: float) -> void:
	for id in Relationships.CHARACTER_IDS:
		var s := Relationships.get_state(id)
		if s:
			s.trust = value
			Events.relationship_changed.emit(id)
	Events.toast.emit("CHEAT: trust set to %.0f for everyone." % value)


func _cheat_grant_flags() -> void:
	for id in ["harlan", "elias", "reyes", "vance"]:
		for flag in ["contacted", "fought_beside", "bandaged_by_player",
				"shared_fire", "shared_food"]:
			Relationships.set_flag(id, flag)
	Events.toast.emit("CHEAT: all intimacy flags granted (window still needs night + camp).")


func _cheat_establish_camp() -> void:
	var camps := get_tree().get_nodes_in_group("camp_site")
	if not camps.is_empty():
		camps[0].debug_establish()


func _cheat_kill_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.take_damage(9999.0, e.global_position + Vector3.FORWARD)
	Events.toast.emit("CHEAT: enemies eliminated.")


func _cheat_skill_xp() -> void:
	for skill_id in MetaProfile.SKILLS:
		MetaProfile.add_skill_xp(skill_id, 100.0)


func _build_pause() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.add_theme_stylebox_override("panel", _stylebox(PANEL_BG))
	_pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pause_panel)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	_pause_panel.add_child(vbox)

	var center := CenterContainer.new()
	vbox.add_child(center)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	inner.custom_minimum_size = Vector2(320, 0)
	center.add_child(inner)

	inner.add_child(_label("PAUSED", 28, ACCENT))
	inner.add_child(_label("Day 1 continues when you are.", 14, Color(0.8, 0.8, 0.8)))

	var resume := Button.new()
	resume.text = "Resume"
	resume.pressed.connect(_toggle_pause)
	inner.add_child(resume)

	var cheats := Button.new()
	cheats.text = "Cheats (dev console, O)"
	cheats.pressed.connect(func():
		_toggle_pause()
		_cheats_panel.visible = true
		_set_mouse_visible(true))
	inner.add_child(cheats)

	var reset := Button.new()
	reset.text = "Manual loop reset (K)"
	reset.pressed.connect(func():
		_toggle_pause()
		LoopManager.manual_reset())
	inner.add_child(reset)

	var quit := Button.new()
	quit.text = "Quit game"
	quit.pressed.connect(func(): get_tree().quit())
	inner.add_child(quit)

	_pause_panel.visible = false


func _build_overlays() -> void:
	# Damage vignette flash
	_vignette = ColorRect.new()
	_vignette.color = Color(0.7, 0.0, 0.0, 0.0)
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vignette)

	# Death / loop-transition fade (covers everything below)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 10
	add_child(fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0.0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade_rect)
	_fade_label = _label("", 24, ACCENT)
	_fade_label.set_anchors_preset(Control.PRESET_CENTER)
	_fade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fade_label.offset_left = -400
	_fade_label.offset_right = 400
	_fade_label.offset_top = -20
	_fade_label.offset_bottom = 20
	fade_layer.add_child(_fade_label)


## ---------------------------------------------------------------------------
## Events wiring
## ---------------------------------------------------------------------------

func _connect_events() -> void:
	Events.player_health_changed.connect(func(h, m): _health_bar.value = h / m * 100.0)
	Events.player_ammo_changed.connect(func(mag, reserve): _ammo_label.text = "%d / %d" % [mag, reserve])
	Events.player_supplies_changed.connect(_refresh_supplies)
	Events.player_damaged.connect(_flash_vignette)
	Events.interaction_prompt_changed.connect(func(t): _prompt_label.text = t)
	Events.hour_changed.connect(_refresh_clock)
	Events.toast.connect(_add_toast)
	Events.hit_confirmed.connect(_show_hitmarker)
	Events.objective_completed.connect(func(_id): _rebuild_objectives())
	Events.loop_started.connect(func(_n): _refresh_static())
	Events.loop_reset_beginning.connect(_show_loop_fade)
	Events.dialogue_requested.connect(_show_dialogue)
	Events.intimate_scene_started.connect(_show_intimacy)


func _refresh_static() -> void:
	_day_label.text = "DAY %d — LOOP %d" % [TimeManager.day, LoopManager.display_loop_number()]
	_refresh_supplies()
	_refresh_clock(TimeManager.hour)


func _refresh_supplies() -> void:
	_supplies_label.text = "Medkits: %d   Rations: %d" % [GameState.medkits, GameState.rations]


func _refresh_clock(_hour: float) -> void:
	_clock_label.text = "%s — %s" % [TimeManager.clock_string(), TimeManager.block_name(TimeManager.get_block(TimeManager.hour))]


## ---------------------------------------------------------------------------
## Toasts
## ---------------------------------------------------------------------------

func _add_toast(text: String) -> void:
	var label := _label(text, 15)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_box.add_child(label)
	if _toast_box.get_child_count() > 6:
		_toast_box.get_child(0).queue_free()
	# Fade out after a beat.
	var tween := create_tween()
	tween.tween_interval(2.8)
	tween.tween_property(label, "modulate:a", 0.0, 1.4)
	tween.tween_callback(label.queue_free)


func _flash_vignette() -> void:
	_vignette.color.a = 0.35
	var tween := create_tween()
	tween.tween_property(_vignette, "color:a", 0.0, 0.4)


## Quick X flash at the crosshair — every confirmed player hit.
func _show_hitmarker() -> void:
	_hitmarker.visible = true
	_hitmarker.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(0.12)
	tween.tween_property(_hitmarker, "modulate:a", 0.0, 0.15)
	tween.tween_callback(func(): _hitmarker.visible = false)


## Death / day-end / manual reset: quick fade to black with the cause line.
## LoopManager reloads the scene shortly after, which rebuilds this HUD fresh.
func _show_loop_fade(cause: String) -> void:
	_fade_label.text = cause + "\nDay 1 begins again."
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_fade_rect, "color:a", 1.0, 0.6)


## ---------------------------------------------------------------------------
## Objectives
## ---------------------------------------------------------------------------

func _rebuild_objectives() -> void:
	for child in _objectives_list.get_children():
		child.queue_free()
	for line in GameState.objectives_text():
		_objectives_list.add_child(_label(line, 14,
			Color(0.8, 0.95, 0.8) if line.begins_with("[x]") else Color(0.85, 0.85, 0.85)))


## ---------------------------------------------------------------------------
## Dialogue
## ---------------------------------------------------------------------------

func _show_dialogue(data: Dictionary) -> void:
	_dialogue_speaker.text = data.get("speaker", "")
	_dialogue_text.text = data.get("text", "")
	for child in _dialogue_buttons.get_children():
		child.queue_free()
	for option in data.get("options", []):
		var btn := Button.new()
		btn.text = option.get("label", "...")
		var action: Callable = option.get("action", Callable())
		btn.pressed.connect(func():
			_dialogue_panel.visible = false
			if not get_tree().paused:
				_set_mouse_visible(false)
			if action.is_valid():
				action.call())
		_dialogue_buttons.add_child(btn)
	_dialogue_panel.visible = true
	_set_mouse_visible(true)


## ---------------------------------------------------------------------------
## Intimate scene placeholder
## ---------------------------------------------------------------------------

func _show_intimacy(id: String) -> void:
	_intimacy_id = id
	var data := Relationships.get_data(id)
	_intimacy_title.text = "NIGHT — %s" % (data.display_name if data else id)
	_intimacy_text.text = ("The camp has gone quiet. %s lingers by the fire a moment too long, and neither of you pretends otherwise.\n\n[SCENE PLACEHOLDER — TODO: implement %s's intimate scene.]"
		% [data.display_name if data else "They", data.display_name if data else id])
	_intimacy_panel.visible = true
	get_tree().paused = true
	_set_mouse_visible(true)


func _close_intimacy() -> void:
	_intimacy_panel.visible = false
	get_tree().paused = false
	Relationships.complete_intimate_scene(_intimacy_id)


## ---------------------------------------------------------------------------
## Pause / mouse
## ---------------------------------------------------------------------------

func _toggle_pause() -> void:
	_paused = not _paused
	_pause_panel.visible = _paused
	get_tree().paused = _paused
	_set_mouse_visible(_paused)


## True while a HUD panel owns the mouse: pause menu, dialogue box, the
## intimate-scene placeholder, or the cheat console. The player consults
## this before capturing the cursor or reacting to mouse input.
## (The stats panel is read-only and does NOT take the mouse.)
func is_ui_open() -> bool:
	return _paused or _dialogue_panel.visible \
		or _intimacy_panel.visible or _cheats_panel.visible


func _set_mouse_visible(visible: bool) -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED)
