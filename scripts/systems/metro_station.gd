class_name MetroStation
extends Node3D
## MetroStation — the elevated station over the cross road (Phase 17).
##
## The 2024 chapter's cheapest fast travel: buy a ticket at the gate, and
## the train (implied between the fade) puts you down at the platform on
## the far side of the viaduct. It also gives the billboard corner a real
## station — concourse, ticket window, railings and a roof.

const TICKET := 20

var interact_distance: float = 4.0
var destination: Vector3 = Vector3(-13.0, 0.6, 8.5)


func _ready() -> void:
	add_to_group("metro_station")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	var here := chapter_id == "chapter_2024"
	visible = here
	# position, not global_position: the tests instantiate this script on
	# its own, and the global setter needs a tree.
	position = Vector3(13.5, 0.0, 8.5)
	rotation.y = -PI * 0.5
	if here:
		add_to_group("interactable")
	else:
		remove_from_group("interactable")


func get_prompt() -> String:
	return tr("hud_prompt_metro") % TICKET


func interact(player: Node3D) -> void:
	if player.has_method("is_driving") and bool(player.call("is_driving")):
		_toast("hud_metro_on_foot")
		return
	if not CombatSystem.spend_money(TICKET):
		_toast("hud_metro_no_money")
		return
	player.global_position = destination
	_toast("hud_metro_ride")
	AudioManager.play_radio()


func _toast(key: String) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key))


# --- Model (primitives, like everything else) --------------------------------

func _build_model() -> void:
	# Concourse slab and the stairs up to the platform.
	_box(Vector3(6.0, 0.12, 5.0), Vector3(0.0, 0.06, 0.0), Color(0.44, 0.44, 0.42))
	for i in 5:
		_box(Vector3(3.2, 0.16, 0.5), Vector3(0.0, 0.16 + i * 0.2, -3.4 + i * 0.5),
			Color(0.55, 0.55, 0.53))
	_box(Vector3(6.0, 0.16, 5.0), Vector3(0.0, 1.2, -1.0), Color(0.5, 0.5, 0.48))
	# Roof over the concourse on four pillars.
	for x in [-2.6, 2.6]:
		for z in [-2.0, 1.8]:
			_add_cylinder(Vector3(x, 0.0, z), 0.12, 2.9, Color(0.4, 0.42, 0.44))
	_box(Vector3(6.4, 0.18, 5.4), Vector3(0.0, 3.0, 0.0), Color(0.36, 0.44, 0.47))
	# Ticket window: a lit booth with a dark slot.
	_box(Vector3(1.8, 1.2, 0.24), Vector3(-1.8, 1.4, 2.2), Color(0.92, 0.9, 0.82))
	_box(Vector3(1.1, 0.24, 0.1), Vector3(-1.8, 1.5, 2.36), Color(0.16, 0.2, 0.22))
	# Railings along the platform edge.
	for z in [-1.6, -1.2]:
		_box(Vector3(6.0, 0.1, 0.08), Vector3(0.0, 1.9, z), Color(0.7, 0.72, 0.7))
	var label := Label3D.new()
	label.text = tr("metro_station_sign")
	label.font_size = 80
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = Color(0.1, 0.3, 0.34)
	label.position = Vector3(0.0, 2.6, 2.42)
	add_child(label)


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node


func _add_cylinder(pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	node.mesh = mesh
	node.position = pos + Vector3(0.0, height * 0.5, 0.0)
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node
