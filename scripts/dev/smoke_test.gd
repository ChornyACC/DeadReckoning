extends Node
## Headless smoke test. Runs only with --headless, uses a throwaway profile file, and exits 0/1.
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path <project folder>

const TEST_PROFILE := "user://smoke_profile.json"

var _failures: int = 0

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		return
	MetaProfile.save_path = TEST_PROFILE
	process_mode = Node.PROCESS_MODE_ALWAYS
	MetaProfile.reset_data()
	_run.call_deferred()

func _check(label: String, ok: bool) -> void:
	print("[%s] %s" % ["PASS" if ok else "FAIL", label])
	if not ok:
		_failures += 1

func _frames(count: int = 3) -> void:
	for i in count:
		await get_tree().process_frame

func _run() -> void:
	await _frames()
	var scene := get_tree().current_scene
	if scene.scene_file_path != String(ProjectSettings.get_setting("application/run/main_scene")):
		return
	_check("main scene has Player", scene.get_node_or_null("Player") != null)
	_check("main scene has medic, patrol, HUD", scene.get_node_or_null("Medic") != null and scene.get_node_or_null("RoadPatrol") != null and scene.get_node_or_null("HUD") != null)

	_check("unknown knowledge id rejected", not MetaProfile.learn("not_in_catalog"))
	_check("learn returns true once", MetaProfile.learn("lena_hoffmann") and not MetaProfile.learn("lena_hoffmann"))

	var patrol := scene.get_node("RoadPatrol") as RoadPatrol
	TimeManager.set_hour(6.0)
	patrol._update_position()
	_check("patrol inactive before 06:30", not patrol.is_active())
	TimeManager.set_hour(6.6)
	patrol._update_position()
	_check("patrol active after 06:30", patrol.is_active())
	var player := scene.get_node("Player") as Player
	player.global_position = Vector3(40.0, 0.5, patrol.global_position.z)
	patrol._process(0.016)
	_check("far player not spotted", not MetaProfile.knows("road_patrol_0630"))
	player.global_position = Vector3(14.0, 0.5, patrol.global_position.z)
	patrol._process(0.016)
	_check("seeing patrol from afar teaches route", MetaProfile.knows("road_patrol_0630") and not LoopManager.is_resetting())
	var satchel := scene.get_node("RouteSatchel") as RouteSatchel
	_check("satchel starts unknown", not MetaProfile.knows("route_schedule"))
	satchel.interact(null)
	_check("satchel teaches the route schedule", MetaProfile.knows("route_schedule"))
	var medic := scene.get_node("Medic") as MedicNpc
	medic.interact(null)
	_check("medic reacts to the schedule", GameState.has_flag("lena_heard_schedule"))
	var soldier := scene.get_node("CheckpointSoldier") as SpeakerNpc
	var letter := scene.get_node("CheckpointLetter") as ClueItem
	soldier.interact(null)
	_check("soldier alone does not teach the brother", MetaProfile.knows("checkpoint_soldier") and not MetaProfile.knows("checkpoint_brother"))
	letter.interact(null)
	soldier.interact(null)
	_check("same-loop brother knowledge does not soften her", MetaProfile.knows("checkpoint_brother") and not GameState.has_flag("soldier_softened"))
	Events.loop_ending.emit("test")
	soldier.interact(null)
	_check("earlier-loop brother knowledge softens her", GameState.has_flag("soldier_softened"))
	var hatch := scene.get_node("PassageHatch") as PassageHatch
	hatch.interact(player)
	_check("first hatch use teaches the passage without moving", MetaProfile.knows("forest_passage") and player.global_position.z < 45.0)
	hatch.interact(player)
	_check("known passage carries the player past the checkpoint", player.global_position.z > 45.0)
	var door := scene.get_node("FacilityDoor") as FacilityDoor
	var note := scene.get_node("HutNote") as ClueItem
	note.interact(null)
	_check("hut note gives the real door code", MetaProfile.knows("facility_password") and KnowledgeCatalog.text_of("facility_password").contains(FacilityDoor.CODE))
	door.try_code("0000")
	_check("wrong code keeps the door shut", door.visible and door.collision_layer != 0)
	door.try_code(FacilityDoor.CODE)
	_check("right code opens the door", not door.visible and door.collision_layer == 0)
	(scene.get_node("OfficerOrders") as ClueItem).interact(null)
	medic.interact(null)
	_check("orders teach officer involvement and Lena reacts", MetaProfile.knows("officer_involvement") and GameState.has_flag("lena_heard_officer"))
	player.global_position = Vector3(1.0, 0.5, patrol.global_position.z)
	patrol._process(0.016)
	await get_tree().create_timer(1.5).timeout
	await _frames(4)
	_check("being spotted on the road ends the loop", MetaProfile.loop_index > 1)
	_check("knowledge survives death", MetaProfile.knows("road_patrol_0630"))

	GameState.set_flag("temp", true)
	var loop_before: int = MetaProfile.loop_index
	LoopManager.request_reset("manual")
	LoopManager.request_reset("manual")
	await _frames(4)
	_check("reset runs exactly once", MetaProfile.loop_index == loop_before + 1)
	_check("temporary state cleared", not GameState.has_flag("temp"))
	_check("knowledge persists across reset", MetaProfile.knows("road_patrol_0630"))
	var new_medic := get_tree().current_scene.get_node_or_null("Medic")
	_check("world rebuilt with medic", new_medic != null)

	TimeManager.set_hour(23.999)
	await get_tree().create_timer(0.5).timeout
	await _frames(4)
	_check("day end triggers reset", MetaProfile.loop_index == loop_before + 2)
	_check("clock restarted", TimeManager.hour < 6.0)

	MetaProfile.wipe()
	LoopManager.request_reset("wipe")
	await _frames(4)
	_check("wipe clears knowledge and restarts at loop 1", MetaProfile.known_ids().is_empty() and MetaProfile.loop_index == 1)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PROFILE))
	print("SMOKE TEST: ", "PASS" if _failures == 0 else "FAIL (%d)" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)
