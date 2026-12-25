class_name RickshawRide
extends Node3D
## RickshawRide — a paid rickshaw hop across the 2024 map (Phase 17).
##
## A parked rickshaw outside the metro, with a puller who knows the lanes
## better than the traffic does: pay the fare, and you are dropped by the
## market on the other side of the map. Cheap, and it never raises heat.

const FARE := 30
const DESTINATION := Vector3(0.0, 0.6, -17.0)

var interact_distance: float = 3.4


func _ready() -> void:
	add_to_group("rickshaw_ride")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	var here := chapter_id == "chapter_2024"
	visible = here
	# position, not global_position: the tests instantiate this script on
	# its own, and the global setter needs a tree.
	position = Vector3(-7.2, 0.0, 3.2)
	rotation.y = PI * 0.35
	if here:
		add_to_group("interactable")
	else:
		remove_from_group("interactable")


func get_prompt() -> String:
	return tr("hud_prompt_rickshaw") % FARE


func interact(player: Node3D) -> void:
	if not CombatSystem.spend_money(FARE):
		_toast("hud_rickshaw_no_money")
		return
	player.global_position = DESTINATION
	_toast("hud_rickshaw_ride")


func _toast(key: String) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key))


# --- Model (primitives, like everything else) --------------------------------

func _build_model() -> void:
	# Three wheels, a low seat and a folding hood — a Dhaka rickshaw.
	for offset in [Vector3(0.0, 0.34, 1.05), Vector3(-0.6, 0.34, -0.55), Vector3(0.6, 0.34, -0.55)]:
		var wheel := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.24
		ring.outer_radius = 0.34
		wheel.mesh = ring
		wheel.rotation.z = PI * 0.5
		wheel.position = offset
		wheel.material_override = CharacterRig.material(Color(0.12, 0.12, 0.13))
		add_child(wheel)
	_box(Vector3(1.1, 0.14, 1.5), Vector3(0.0, 0.62, 0.0), Color(0.3, 0.16, 0.14))
	_box(Vector3(1.0, 0.5, 0.16), Vector3(0.0, 0.95, -0.7), Color(0.62, 0.2, 0.18))
	_box(Vector3(1.1, 0.12, 1.2), Vector3(0.0, 1.62, -0.2), Color(0.16, 0.18, 0.22))
	for x in [-0.5, 0.5]:
		_box(Vector3(0.07, 0.7, 0.07), Vector3(x, 1.28, -0.72), Color(0.22, 0.22, 0.24))
	# Handlebar and seat for the puller.
	_box(Vector3(0.9, 0.06, 0.06), Vector3(0.0, 1.06, 1.15), Color(0.18, 0.18, 0.2))
	_box(Vector3(0.5, 0.1, 0.4), Vector3(0.0, 0.86, 0.85), Color(0.24, 0.16, 0.14))


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node
