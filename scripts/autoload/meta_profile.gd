extends Node
## Persistent player knowledge. Survives loop resets and is saved as versioned JSON.

const SCHEMA_VERSION := 1

var save_path: String = "user://meta_profile.json"
var loop_index: int = 1
var _knowledge: Dictionary = {}
## Not saved: IDs learned since the current loop began. Lets dialogue tell "knew it from an earlier loop" apart.
var _learned_this_loop: Dictionary = {}

func _ready() -> void:
	load_profile()
	Events.loop_ending.connect(func(_reason: String) -> void: _learned_this_loop.clear())

func knew_before_loop(id: String) -> bool:
	return _knowledge.has(id) and not _learned_this_loop.has(id)

func knows(id: String) -> bool:
	return _knowledge.has(id)

func known_ids() -> Array:
	return _knowledge.keys()

## Returns true only when the knowledge is new.
func learn(id: String) -> bool:
	if not KnowledgeCatalog.has_entry(id):
		push_error("Unknown knowledge id: %s" % id)
		return false
	if _knowledge.has(id):
		return false
	_knowledge[id] = true
	_learned_this_loop[id] = true
	save()
	Events.knowledge_learned.emit(id)
	return true

func reset_data() -> void:
	_knowledge.clear()
	_learned_this_loop.clear()
	loop_index = 1

## Dev tool: erase all persistent knowledge. loop_index is 0 so the following reset lands on loop 1.
func wipe() -> void:
	reset_data()
	loop_index = 0
	save()

func save() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write profile: %s" % save_path)
		return
	file.store_string(JSON.stringify({
		"schema_version": SCHEMA_VERSION,
		"loop_index": loop_index,
		"knowledge": _knowledge.keys(),
	}, "\t"))

func load_profile() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not (parsed is Dictionary) or int(parsed.get("schema_version", 0)) != SCHEMA_VERSION:
		push_warning("Profile at %s is unreadable or from another schema; starting fresh." % save_path)
		return
	loop_index = int(parsed.get("loop_index", 1))
	_knowledge.clear()
	for id: Variant in parsed.get("knowledge", []):
		if KnowledgeCatalog.has_entry(String(id)):
			_knowledge[String(id)] = true
