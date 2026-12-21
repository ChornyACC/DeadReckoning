extends Node
## ============================================================================
## SMOKE TEST (dev-only autoload; remove from project.godot for release)
## ----------------------------------------------------------------------------
## Runs automatically at boot in headless mode and exercises the core loop,
## relationship gating, intimacy placeholder flow and reset semantics.
## Run with:
##   godot --headless --path . 
## It prints PASS/FAIL lines and quits with exit code 0/1.
## ============================================================================

var _failures: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	## Run the suite ONLY when the engine is headless (dev/CI runs). In a
	## normal windowed session this autoload silently removes itself, so the
	## line can stay enabled in project.godot permanently.
	if DisplayServer.get_name() == "headless":
		_run()
	else:
		queue_free()


func _run() -> void:
	await _frames(10)

	# --- Boot sanity ---------------------------------------------------------
	_check(get_tree().current_scene != null, "main scene loaded")
	_check(TimeManager.hour > TimeManager.START_HOUR, "time is advancing")
	var player: Node = get_tree().get_first_node_in_group("player")
	_check(player != null, "player spawned")
	_check(get_tree().get_nodes_in_group("squad").size() == 4, "4 squad members spawned")
	_check(get_tree().get_nodes_in_group("enemies").size() == 6, "6 enemies spawned")
	var crates := 0
	for node in get_tree().current_scene.find_children("*", "LootCrate", true, false):
		crates += 1
	_check(crates == 5, "5 loot crates placed")

	# If the world didn't come up, later tests would crash on null refs.
	# Report what we have and bail out.
	if player == null or get_tree().current_scene == null:
		_report()
		return

	# --- Relationship gating -------------------------------------------------
	var check: Dictionary = Relationships.check_intimacy_window("elias")
	_check(check["allowed"] == false, "intimacy blocked before conditions")
	_check(check["reason"] != "", "blocked reason is human-readable")

	GameState.set_flag("camp_established")
	TimeManager.hour = 21.0
	Relationships.get_state("elias").trust = 60.0
	Relationships.set_flag("elias", "shared_fire")
	check = Relationships.check_intimacy_window("elias")
	_check(check["allowed"] == true, "intimacy window opens when conditions met: " + str(check["reason"]))

	# --- Intimacy placeholder flow (HUD panel + pause) -----------------------
	var started := [false]
	Events.intimate_scene_started.connect(func(_id): started[0] = true)
	Relationships.start_intimate_scene("elias")
	await _frames(5)
	_check(started[0], "intimate placeholder scene started")
	_check(get_tree().paused, "tree paused during intimate scene")
	Relationships.complete_intimate_scene("elias")
	get_tree().paused = false  # HUD "Continue" does this
	_check(Relationships.has_flag("elias", "intimacy_day1"), "post-scene flag set")

	# --- Loot grant path -----------------------------------------------------
	for node in get_tree().current_scene.get_children():
		if node is LootCrate and node.loot_type == "ammo":
			var before: int = GameState.ammo_reserve
			node._grant()
			_check(GameState.ammo_reserve == before + 24, "ammo crate grants 24 rounds")
			break

	# --- Player hitscan pipeline ---------------------------------------------
	## Teleports an enemy onto the player's aim ray, lets the physics server
	## sync one step, then fires. Includes diagnostics if it still fails.
	var shooter: Node = get_tree().get_first_node_in_group("player")
	var target: Node = get_tree().get_first_node_in_group("enemies")
	if shooter and target:
		var hp_before: float = target.health
		var cam: Camera3D = shooter._camera
		var aim_dir := -cam.global_transform.basis.z
		target.global_position = cam.global_position + aim_dir * 8.0
		await get_tree().physics_frame
		await get_tree().physics_frame
		var probe := PhysicsRayQueryParameters3D.create(
			cam.global_position, cam.global_position + aim_dir * 300.0,
			5, [shooter.get_rid()])
		var probe_hit: Dictionary = shooter.get_world_3d().direct_space_state.intersect_ray(probe)
		print("DIAG enemy at %s, ray hit %s at %s" % [
			target.global_position,
			probe_hit.get("collider", "<nothing>"),
			probe_hit.get("position", Vector3.ZERO)])
		shooter._try_shoot()
		_check(target.health < hp_before, "player hitscan damages enemy")
	else:
		_check(false, "player hitscan damages enemy (missing player/enemy)")

	# --- Cheat path: force-establish camp ------------------------------------
	var camps := get_tree().get_nodes_in_group("camp_site")
	_check(not camps.is_empty(), "camp site exists")
	if not camps.is_empty():
		camps[0].debug_establish()
		_check(GameState.has_flag("camp_established"), "cheat establish-camp works")
		GameState.flags.erase("camp_established")  # keep the reset test honest

	# --- Death -> instant loop ----------------------------------------------
	var loops_before: int = LoopManager.loop_count
	var loop_fired := [false]
	Events.loop_started.connect(func(_n): loop_fired[0] = true)
	if player != null and is_instance_valid(player):
		player.take_damage(9999.0)
	await _seconds(3.0)
	_check(loop_fired[0], "death triggered loop")
	_check(LoopManager.loop_count == loops_before + 1, "loop counter incremented")

	var player2: Node = get_tree().get_first_node_in_group("player")
	_check(player2 != null and not player2.is_dead, "player respawned fresh after loop")
	_check(GameState.flags.is_empty(), "volatile flags wiped on loop")
	_check(Relationships.get_trust("elias") == Relationships.get_data("elias").baseline_trust,
		"relationship trust reset to baseline on loop")
	_check(not Relationships.has_flag("elias", "intimacy_day1"),
		"per-loop relationship flags wiped on loop")

	# --- Day end -> forced loop ---------------------------------------------
	var loops_before2: int = LoopManager.loop_count
	TimeManager.hour = 23.995
	await _seconds(4.0)
	_check(LoopManager.loop_count == loops_before2 + 1, "day end forced a loop")

	# --- Meta persistence ----------------------------------------------------
	## NOTE: the meta profile is DESIGNED to persist across runs, so expected
	## values are relative to whatever the profile already had.
	var lvl_before := MetaProfile.skill_level("looting")
	MetaProfile.add_skill_xp("looting", 250)
	MetaProfile.set_meta_flag("knows_farm_patrol")
	await _seconds(0.2)
	_check(MetaProfile.skill_level("looting") == clampi(lvl_before + 2, 1, MetaProfile.MAX_SKILL_LEVEL),
		"skill levels from XP")
	_check(MetaProfile.has_meta_flag("knows_farm_patrol"), "meta flags persist in memory")

	_report()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _check(cond: bool, what: String) -> void:
	if cond:
		print("PASS: " + what)
	else:
		_failures.append(what)
		print("FAIL: " + what)


func _report() -> void:
	if _failures.is_empty():
		print("SMOKE OK — all checks passed")
		get_tree().quit(0)
	else:
		print("SMOKE FAILED — %d failures" % _failures.size())
		get_tree().quit(1)
