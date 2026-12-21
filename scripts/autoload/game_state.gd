extends Node
## Current-loop state only. Everything here is wiped on every loop reset.

var flags: Dictionary = {}
## Debug-menu switch. Deliberately survives loop resets.
var god_mode: bool = false

func set_flag(id: String, value: bool = true) -> void:
	flags[id] = value

func has_flag(id: String) -> bool:
	return bool(flags.get(id, false))

func reset() -> void:
	flags.clear()
