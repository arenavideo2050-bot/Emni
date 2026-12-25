class_name Safehouse
extends Node3D
## Safehouse — a roadside hut where you can rest (Phase 12).
##
## Resting heals you, calls the patrol off and writes the save, so there
## is always somewhere to reset a bad chase without losing progress.

const COOLDOWN := 8.0

var interact_distance: float = 3.4

var _cooldown: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("safehouse")
	# Phase 17: a roof is cover during a blackout drill.
	add_to_group("shelter")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	if chapter_id == "chapter_1971":
		global_position = Vector3(11.0, 0.0, 16.0)
	else:
		global_position = Vector3(7.5, 0.0, 17.5)
	rotation.y = PI


func get_prompt() -> String:
	return tr("hud_prompt_rest")


func interact(_player: Node3D) -> void:
	if _cooldown > 0.0:
		return
	CombatSystem.heal_player(9999.0)
	var director := get_tree().get_first_node_in_group("pursuit")
	if director != null and director.has_method("clear"):
		director.call("clear")
	SaveSystem.set_player_position(global_position + Vector3(0.0, 0.5, 2.0))
	SaveSystem.save_data()
	_cooldown = COOLDOWN
	_toast("hud_rest_ok")


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)


func _toast(key: String) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key))


# --- Model (primitives, like everything else) -----------------------------------

func _build_model() -> void:
	_box(Vector3(5.2, 0.1, 4.2), Vector3(0.0, 0.05, 0.0), Color(0.46, 0.41, 0.34))
	_box(Vector3(4.4, 2.4, 3.4), Vector3(0.0, 1.2, 0.0), Color(0.78, 0.7, 0.55))
	_box(Vector3(4.8, 0.16, 3.8), Vector3(0.0, 2.5, 0.0), Color(0.36, 0.3, 0.24))
	_box(Vector3(4.6, 0.12, 3.9), Vector3(0.0, 2.62, 0.0), Color(0.55, 0.42, 0.28))
	# Door and window.
	_box(Vector3(1.0, 1.9, 0.08), Vector3(0.0, 0.95, 1.72), Color(0.34, 0.26, 0.18))
	_box(Vector3(0.9, 0.8, 0.08), Vector3(-1.4, 1.5, 1.72), Color(0.28, 0.34, 0.4))
	# Charpai (rope bed) and a water pot outside.
	_box(Vector3(1.9, 0.14, 0.9), Vector3(2.6, 0.55, 1.0), Color(0.66, 0.56, 0.4))
	for x in [1.8, 3.4]:
		_box(Vector3(0.12, 0.55, 0.12), Vector3(x, 0.27, 1.0), Color(0.4, 0.3, 0.2))
	_box(Vector3(0.5, 0.6, 0.5), Vector3(-2.6, 0.3, 1.3), Color(0.55, 0.4, 0.3))
	_box(Vector3(1.8, 0.55, 0.12), Vector3(0.0, 2.9, 1.9), Color(0.92, 0.86, 0.7))
	var label := Label3D.new()
	label.text = tr("rest_sign")
	label.font_size = 56
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = Color(0.16, 0.11, 0.08)
	label.position = Vector3(0.0, 2.9, 1.97)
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
