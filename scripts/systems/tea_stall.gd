class_name TeaStall
extends Node3D
## TeaStall — a roadside tea stall (Phase 12).
##
## A cup of tea costs a few taka and puts your health back to full, which
## matters more than money once the patrol starts shooting.

const PRICE := 15
const COOLDOWN := 5.0

var interact_distance: float = 3.0

var _cooldown: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("tea_stall")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	if chapter_id == "chapter_1971":
		global_position = Vector3(6.2, 0.0, 13.5)
	else:
		global_position = Vector3(6.2, 0.0, 13.5)
	rotation.y = -PI * 0.5


func get_prompt() -> String:
	return tr("hud_prompt_tea") % PRICE


func interact(_player: Node3D) -> void:
	if _cooldown > 0.0:
		return
	if CombatSystem.health >= CombatSystem.get_max_health() - 0.5:
		_toast("hud_tea_full")
		return
	if not CombatSystem.spend_money(PRICE):
		_toast("hud_tea_no_money")
		return
	CombatSystem.heal_player(9999.0)
	_cooldown = COOLDOWN
	_toast("hud_tea_ok")


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)


func _toast(key: String) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key))


# --- Model (primitives, like everything else) -----------------------------------

func _build_model() -> void:
	_box(Vector3(3.0, 0.1, 1.8), Vector3(0.0, 0.05, 0.0), Color(0.5, 0.45, 0.36))
	_box(Vector3(2.6, 0.9, 0.6), Vector3(0.0, 0.5, 0.2), Color(0.56, 0.4, 0.26))
	_box(Vector3(2.8, 0.08, 0.74), Vector3(0.0, 0.98, 0.2), Color(0.35, 0.28, 0.2))
	for x in [-1.25, 1.25]:
		for z in [-0.7, 0.9]:
			_box(Vector3(0.1, 2.2, 0.1), Vector3(x, 1.1, z), Color(0.35, 0.28, 0.2))
	_box(Vector3(3.2, 0.06, 2.2), Vector3(0.0, 2.24, 0.1), Color(0.62, 0.5, 0.3))
	# Kettle and cups on the counter.
	_box(Vector3(0.4, 0.4, 0.4), Vector3(-0.5, 1.2, 0.2), Color(0.5, 0.5, 0.52))
	_box(Vector3(0.3, 0.18, 0.3), Vector3(0.15, 1.09, 0.25), Color(0.92, 0.9, 0.84))
	_box(Vector3(0.3, 0.18, 0.3), Vector3(0.6, 1.09, 0.25), Color(0.92, 0.9, 0.84))
	# Bench for customers.
	_box(Vector3(1.6, 0.1, 0.4), Vector3(0.0, 0.5, -0.62), Color(0.45, 0.33, 0.22))
	for x in [-0.65, 0.65]:
		_box(Vector3(0.1, 0.5, 0.34), Vector3(x, 0.25, -0.62), Color(0.3, 0.24, 0.18))
	_box(Vector3(1.8, 0.6, 0.12), Vector3(0.0, 2.6, -1.0), Color(0.94, 0.88, 0.72))
	var label := Label3D.new()
	label.text = tr("tea_sign")
	label.font_size = 64
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = Color(0.15, 0.1, 0.07)
	label.position = Vector3(0.0, 2.6, -0.93)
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
