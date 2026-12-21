class_name KnowledgeCatalog
extends RefCounted
## Authoritative list of knowledge IDs. MetaProfile rejects IDs that are not listed here.
## Placeholder content for the ambush-opening test area; not approved story canon.

const ENTRIES := {
	"lena_hoffmann": {
		"title": "The squad medic",
		"text": "A medic survived the ambush. Working name: Lena Hoffmann (placeholder).",
	},
	"road_patrol_0630": {
		"title": "Patrol on the road",
		"text": "At about 06:30 a three-man patrol walks the road. Anyone near it is spotted.",
	},
	"route_schedule": {
		"title": "The route schedule",
		"text": "A dead courier at the farmstead carried our convoy's route and hour. The ambush was planned.",
	},
}

static func has_entry(id: String) -> bool:
	return ENTRIES.has(id)

static func title_of(id: String) -> String:
	return String(ENTRIES[id]["title"]) if ENTRIES.has(id) else id

static func text_of(id: String) -> String:
	return String(ENTRIES[id]["text"]) if ENTRIES.has(id) else ""
