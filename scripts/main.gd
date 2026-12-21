extends Node3D
## ============================================================================
## MAIN — Day 1 bootstrap. Everything else is built from here.
## ----------------------------------------------------------------------------
## Boot order (all in _ready, before the first frame):
##   1. LevelBuilder builds the world (env, terrain, zones, props) -> sun.
##   2. Player spawns at the wreckage, joins group "player".
##   3. Squad members spawn scattered, each with their CharacterData resource.
##   4. Enemies spawn on their deterministic patrols.
##   5. HUD mounts.
##   6. The sun is wired to TimeManager.hour_changed — continuous time made
##      visible. This is a big part of the time-loop FEELING: you watch the
##      light die and you know what that means.
##
## Loop behavior: this whole tree is destroyed and rebuilt by LoopManager's
## reload_current_scene(). No state lives here — only wiring.
## ============================================================================

var _sun: DirectionalLight3D


func _ready() -> void:
	# 1) World
	var builder := LevelBuilder.new()
	add_child(builder)
	_sun = builder.build()

	# 2) Player
	var player := Player.new()
	player.position = LevelBuilder.LAYOUT["player_spawn"]
	add_child(player)

	# 3) Squad — scattered at deliberately uneven distances/risk levels.
	var squad_ids := ["harlan", "elias", "reyes", "vance"]
	for i in squad_ids.size():
		var id: String = squad_ids[i]
		var member := SquadMember.new()
		member.data = Relationships.get_data(id)
		member.position = LevelBuilder.LAYOUT["squad"][id]
		member.player = player
		# Spread the follow-formation into four slots around the player.
		member.form_offset = Vector3(sin(TAU * i / 4.0) * 1.8, 0.0, cos(TAU * i / 4.0) * 1.8)
		add_child(member)

	# 4) Enemies — each patrol gets its members spaced along its waypoints.
	for patrol in LevelBuilder.LAYOUT["patrols"]:
		var points: Array[Vector3] = []
		for p in patrol["points"]:
			points.append(Vector3(p.x, 1.0, p.y))
		for j in patrol["count"]:
			var enemy := Enemy.new()
			enemy.patrol_points = points
			enemy.position = points[j % points.size()] + Vector3(1.5 * j, 0, 0)
			add_child(enemy)

	# 5) HUD
	add_child(GameHUD.new())

	# 6) Continuous time -> light. Dawn east, dusk west, dark at night.
	Events.hour_changed.connect(_on_hour_changed)
	_on_hour_changed(TimeManager.hour)

	# Opening beat (repeats every loop on purpose — it's the "mission brief").
	Events.toast.emit("DAY 1 — You woke up in the wreck. The squad is scattered.")
	Events.toast.emit("Find them. Scavenge. Establish a camp before dark.")


## Sun animation: elevation peaks at midday, fades to near-dark at night.
## Cheap but effective; replace with a proper day/night sky cycle later.
func _on_hour_changed(hour: float) -> void:
	if _sun == null:
		return
	var t := clampf((hour - TimeManager.START_HOUR) / (TimeManager.END_HOUR - TimeManager.START_HOUR), 0.0, 1.0)
	var arc := sin(t * PI)  # 0 at dawn/dusk, 1 at midday

	_sun.rotation_degrees = Vector3(-15.0 - 60.0 * arc, -35.0, 0.0)
	_sun.light_energy = maxf(0.06, arc * 1.25)
	# Warm at the edges of the day, neutral at noon.
	_sun.light_color = Color(1.0, 0.55, 0.3).lerp(Color(1.0, 0.97, 0.9), arc)
