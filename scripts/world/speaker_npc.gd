class_name SpeakerNpc
extends Interactable
## PLACEHOLDER capsule NPC whose lines come from DialogueCatalog.SPEAKERS[speaker_id].
## Characters here are unapproved stand-ins, not story canon.

var speaker_id: String = ""
var prompt: String = "[E] Talk"
var body_color: Color = Color(0.5, 0.4, 0.3)

func _ready() -> void:
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	var mat := StandardMaterial3D.new()
	mat.albedo_color = body_color
	capsule.material = mat
	mesh.mesh = capsule
	mesh.position.y = 0.9
	add_child(mesh)
	var shape := CollisionShape3D.new()
	var shape_capsule := CapsuleShape3D.new()
	shape_capsule.radius = 0.4
	shape_capsule.height = 1.8
	shape.shape = shape_capsule
	shape.position.y = 0.9
	add_child(shape)

func get_prompt() -> String:
	return prompt

func interact(_player: Node) -> void:
	Events.notify.emit(DialogueCatalog.speak(speaker_id))
