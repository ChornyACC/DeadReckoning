class_name RouteSatchel
extends Interactable
## PLACEHOLDER story item: a dead courier's satchel holding the convoy route schedule.
## Reading it is the first evidence that the ambush was planned (GAME_DESIGN.md 12A, Proposed).

func get_prompt() -> String:
	return "[E] Search the satchel"

func interact(_player: Node) -> void:
	if MetaProfile.learn("route_schedule"):
		Events.notify.emit("A courier's satchel. A route schedule: today's convoy, our road, the hour, the bend. Marked in advance.")
	else:
		Events.notify.emit("The route schedule. Our convoy is circled.")
