class_name BuildingDoor
extends Node3D
## BuildingDoor — a door you can open (Phase 24).
##
## The street-side doors carry an `interior_kind` ("teahouse", "shop") and put
## the player into the matching room through `InteriorBuilder`. The doors
## *inside* the rooms carry `EXIT_KIND` and do the opposite. Same node, same
## prompt contract as every other interactable, so the E key needs no special
## case.

const EXIT_KIND := "exit"

@export var interior_kind: String = "teahouse"
## Localisation key for the place name, e.g. "place_teahouse".
@export var label_key: String = "place_teahouse"

var interact_distance: float = 2.6


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("building_door")
	_build_model()


func get_prompt() -> String:
	if interior_kind == EXIT_KIND:
		return tr("hud_prompt_leave")
	return tr("hud_prompt_enter") % tr(label_key)


func interact(player: Node3D) -> void:
	if not is_inside_tree():
		return
	var interior := get_tree().get_first_node_in_group("interior_builder")
	if interior == null:
		return
	if interior_kind == EXIT_KIND:
		interior.call("exit_room", player)
		return
	interior.call("enter", player, interior_kind, global_position + _facing_offset())


## Step out of the doorway, not into the wall.
func _facing_offset() -> Vector3:
	var forward := global_transform.basis.z
	forward.y = 0.0
	return forward.normalized() * 1.2


func _build_model() -> void:
	_box(Vector3(1.8, 2.4, 0.2), Vector3(0.0, 1.2, 0.0), Color(0.34, 0.24, 0.16))
	_box(Vector3(1.4, 2.1, 0.26), Vector3(0.0, 1.05, 0.02), Color(0.5, 0.36, 0.22))
	_box(Vector3(2.1, 0.16, 0.4), Vector3(0.0, 2.45, 0.0), Color(0.6, 0.56, 0.48))
	_box(Vector3(0.12, 0.12, 0.12), Vector3(0.52, 1.05, 0.16), Color(0.9, 0.8, 0.4))


func _box(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node
