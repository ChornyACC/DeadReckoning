class_name PassageHatch
extends Interactable
## PLACEHOLDER secret passage entrance. The first use is the discovery; once known, it
## carries the player under the checkpoint to "exit_position" (GAME_DESIGN.md 12A).

var knowledge_id: String = "forest_passage"
var exit_position: Vector3 = Vector3.ZERO

func get_prompt() -> String:
	return "[E] Crawl through the passage" if MetaProfile.knows(knowledge_id) else "[E] Open the hatch"

func interact(player: Node) -> void:
	if MetaProfile.learn(knowledge_id):
		Events.notify.emit("An old cellar hatch half hidden in the undergrowth. A low tunnel runs south, under the road.")
		return
	var body := player as CharacterBody3D
	if body == null:
		return
	body.global_position = exit_position
	body.velocity = Vector3.ZERO
	Events.notify.emit("You crawl through the dark tunnel and climb out beyond the checkpoint.")
