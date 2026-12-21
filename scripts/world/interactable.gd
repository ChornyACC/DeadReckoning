class_name Interactable
extends StaticBody3D
## Base class for anything the player can look at and press E on.

func get_prompt() -> String:
	return ""

func interact(_player: Node) -> void:
	pass
