class_name DeliveryJob
extends Node3D
## DeliveryJob — the courier desk under the billboard (Phase 17).
##
## The 2024 answer to the camp chore board: take a parcel, get it across
## the jam before the customer gives up, and collect the fee. Same rhythm
## as JobBoard (accept, run, get paid) but on a scooter-sized clock and
## with its own pay, so the two never feel like the same kiosk.

const PAY := 90
const TIME_LIMIT := 90.0
const REACH_RADIUS := 3.5
const COOLDOWN := 12.0

var interact_distance: float = 3.4

var _active: bool = false
var _time_left: float = 0.0
var _cooldown: float = 0.0
var _target: Node3D = null


func _ready() -> void:
	add_to_group("delivery_job")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	var here := chapter_id == "chapter_2024"
	visible = here
	# position, not global_position: the tests instantiate this script on
	# its own, and the global setter needs a tree.
	position = Vector3(9.6, 0.0, 11.4)
	rotation.y = -PI * 0.25
	set_process(here)
	if here:
		add_to_group("interactable")
	else:
		remove_from_group("interactable")


func get_prompt() -> String:
	return tr("hud_prompt_delivery") % PAY


func is_job_active() -> bool:
	return _active


func time_left() -> float:
	return _time_left


func interact(_player: Node3D) -> void:
	if _active or _cooldown > 0.0:
		return
	_begin()


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not _active:
		return
	_time_left = maxf(_time_left - delta, 0.0)
	var player := _player_body()
	if player != null and is_instance_valid(_target):
		if player.global_position.distance_to(_target.global_position) <= REACH_RADIUS:
			_finish(true)
			return
	if _time_left <= 0.0:
		_finish(false)


func _begin() -> void:
	_active = true
	_time_left = TIME_LIMIT
	var spots := _spots()
	_target = _make_target(spots[randi() % spots.size()])
	_toast_amount("hud_delivery_start", int(TIME_LIMIT), PAY)


func _finish(done: bool) -> void:
	_active = false
	_cooldown = COOLDOWN
	if is_instance_valid(_target):
		_target.queue_free()
	_target = null
	if done:
		CombatSystem.add_money(PAY)
		_toast_amount("hud_delivery_done", PAY)
	else:
		_toast("hud_delivery_failed")


func _spots() -> Array:
	return [
		Vector3(-18.0, 0.0, -6.0),
		Vector3(16.0, 0.0, -12.0),
		Vector3(0.0, 0.0, 20.0),
	]


func _make_target(pos: Vector3) -> Node3D:
	var beacon := Node3D.new()
	beacon.name = "DeliveryTarget"
	beacon.add_to_group("delivery_target")

	var pillar := CylinderMesh.new()
	pillar.top_radius = 1.3
	pillar.bottom_radius = 1.3
	pillar.height = 9.0
	pillar.radial_segments = 16
	pillar.cap_top = false
	pillar.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = pillar
	beam.position.y = 4.5
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(1.0, 0.72, 0.3, 0.14)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.material_override = beam_mat
	beacon.add_child(beam)

	var ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.0
	disc.bottom_radius = 2.0
	disc.height = 0.06
	disc.radial_segments = 20
	ring.mesh = disc
	ring.position.y = 0.06
	ring.material_override = CharacterRig.material(Color(0.98, 0.74, 0.32))
	beacon.add_child(ring)

	var parent := get_parent()
	if parent == null:
		return beacon
	parent.add_child(beacon)
	beacon.global_position = pos
	return beacon


func _player_body() -> Node3D:
	for node in get_tree().get_nodes_in_group("player"):
		var body := node as Node3D
		if body != null:
			return body
	return null


func _toast(key: String) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key))


func _toast_amount(key: String, first: int, second: int = -1) -> void:
	if not is_inside_tree():
		return
	var text := tr(key) % [first, second] if second >= 0 else tr(key) % first
	get_tree().call_group("hud", "show_toast", text)


# --- Model (primitives, like everything else) --------------------------------

func _build_model() -> void:
	_box(Vector3(2.2, 0.1, 1.2), Vector3(0.0, 0.05, 0.0), Color(0.38, 0.38, 0.36))
	_box(Vector3(1.9, 1.0, 0.12), Vector3(0.0, 0.9, -0.45), Color(0.9, 0.88, 0.8))
	_box(Vector3(1.9, 0.1, 0.9), Vector3(0.0, 1.42, 0.0), Color(0.84, 0.82, 0.74))
	for x in [-0.85, 0.85]:
		_box(Vector3(0.1, 1.4, 0.1), Vector3(x, 0.7, -0.45), Color(0.3, 0.3, 0.32))
	# Stacked parcels.
	for i in 3:
		_box(Vector3(0.5, 0.34, 0.5), Vector3(-0.6 + i * 0.6, 0.22, 0.5),
			Color(0.72, 0.58, 0.36).darkened(i * 0.06))
	var label := Label3D.new()
	label.text = tr("delivery_sign")
	label.font_size = 56
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = Color(0.16, 0.24, 0.26)
	label.position = Vector3(0.0, 1.6, 0.0)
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
