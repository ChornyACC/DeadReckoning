class_name ClueItem
extends Interactable
## PLACEHOLDER searchable object that teaches one knowledge ID.

var prompt: String = "[E] Examine"
var knowledge_id: String = ""
var first_text: String = ""
var repeat_text: String = ""

func get_prompt() -> String:
	return prompt

func interact(_player: Node) -> void:
	if MetaProfile.learn(knowledge_id):
		Events.notify.emit(first_text)
	else:
		Events.notify.emit(repeat_text)
