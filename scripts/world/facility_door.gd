class_name FacilityDoor
extends Interactable
## PLACEHOLDER locked facility door. The code is learned from a note at the checkpoint hut
## (knowledge "facility_password"; its text must contain CODE).

const CODE := "4417"

var _open: bool = false

func get_prompt() -> String:
	return "" if _open else "[E] Enter the door code"

func interact(_player: Node) -> void:
	if not _open:
		Events.code_entry_requested.emit(self)

func try_code(text: String) -> void:
	if _open:
		return
	if text == CODE:
		_open = true
		visible = false
		collision_layer = 0
		collision_mask = 0
		Events.notify.emit("The lock clicks. The door swings open.")
	else:
		Events.notify.emit("Wrong code. The lock stays shut.")
