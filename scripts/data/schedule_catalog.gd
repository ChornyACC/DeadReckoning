class_name ScheduleCatalog
extends RefCounted
## PLACEHOLDER world schedules. A scheduled walker's position is a pure function of the world
## clock, so it repeats identically every loop; that repeatability is what the player learns.
## Walkers move in a straight line along z from start_z to end_z at "speed" m/s (real time),
## beginning at start_hour. "knowledge" is taught when the player sees it; it must exist in
## KnowledgeCatalog.

const ENTRIES := {
	"road_patrol": {
		"node_name": "RoadPatrol",
		"start_hour": 6.5,
		"start_z": -60.0,
		"end_z": 60.0,
		"speed": 1.5,
		"x": 0.0,
		"offsets_x": [-1.2, 0.0, 1.2],
		"knowledge": "road_patrol_0630",
		"spot_range_standing": 10.0,
		"spot_range_crouching": 6.0,
		"seen_from_afar_range": 30.0,
	},
}

static func ids() -> Array:
	return ENTRIES.keys()

static func get_entry(id: String) -> Dictionary:
	return ENTRIES.get(id, {})
