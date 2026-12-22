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
	"forest_passage": {
		"title": "The forest passage",
		"text": "An old cellar hatch in the east forest leads through a tunnel to the far side of the checkpoint.",
	},
	"facility_password": {
		"title": "The facility door code",
		"text": "A note in the checkpoint hut gives the facility door code: 4417.",
	},
	"officer_involvement": {
		"title": "The officer's orders",
		"text": "In the facility, orders signed by a German officer outside our squad show he sold the convoy's route.",
	},
	"checkpoint_soldier": {
		"title": "The checkpoint soldier",
		"text": "A Soviet soldier holds a checkpoint at the south end of the road. She distrusts us and refuses passage.",
	},
	"checkpoint_brother": {
		"title": "Her brother up north",
		"text": "A letter at the checkpoint shows the soldier's brother serves at a northern communications post and has gone silent.",
	},
}

static func has_entry(id: String) -> bool:
	return ENTRIES.has(id)

static func title_of(id: String) -> String:
	return String(ENTRIES[id]["title"]) if ENTRIES.has(id) else id

static func text_of(id: String) -> String:
	return String(ENTRIES[id]["text"]) if ENTRIES.has(id) else ""
