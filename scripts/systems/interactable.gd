class_name Interactable
extends Node3D
## Base class for everything the player can interact with (NPCs in
## Phase 2, notice boards, documents, doors...). Subclasses override
## interact() and set prompt_text / interact_distance.

@export var prompt_text: String = "Interact"
@export var interact_distance: float = 2.5


func _ready() -> void:
	add_to_group("interactable")


func get_prompt() -> String:
	return prompt_text


func interact(_player: Node3D) -> void:
	push_warning("Interactable.interact() not implemented for %s" % name)
