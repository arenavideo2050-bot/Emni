class_name JobBoard
extends Node3D
## JobBoard — the camp's volunteer work board (Phase 16).
##
## Take a chore, walk to the gold beam, come back paid. It is the on-foot
## cousin of the fare stand: no mission chain, no menu, just work.

const PAY := 60
const TIME_LIMIT := 70.0
const REACH_RADIUS := 4.0
const COOLDOWN := 8.0

var interact_distance: float = 3.2

var _active: bool = false
var _time_left: float = 0.0
var _cooldown: float = 0.0
var _target: Node3D


func _ready() -> void:
	add_to_group("job_board")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	global_position = Vector3(2.6, 0.0, 8.4)
	rotation.y = -PI * 0.35
	# Only the camp has a work board; elsewhere it is not interactable.
	var in_camp := chapter_id == "chapter_1971"
	visible = in_camp
	set_process(in_camp)
	set_physics_process(in_camp)
	if in_camp:
		add_to_group("interactable")
	else:
		remove_from_group("interactable")


func get_prompt() -> String:
	return tr("hud_prompt_job") % PAY


func is_job_active() -> bool:
	return _active


func interact(_player: Node3D) -> void:
	if _active or _cooldown > 0.0:
		return
	_begin_job()


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not _active:
		return
	_time_left = maxf(_time_left - delta, 0.0)
	var player := _player_body()
	if player != null and is_instance_valid(_target):
		if player.global_position.distance_to(_target.global_position) <= REACH_RADIUS:
			_finish_job(true)
			return
	if _time_left <= 0.0:
		_finish_job(false)


func _begin_job() -> void:
	_active = true
	_time_left = TIME_LIMIT
	var spots := _spots()
	_target = _make_target(spots[randi() % spots.size()])
	get_tree().call_group("hud", "show_toast",
		tr("hud_job_started") % [int(TIME_LIMIT), PAY])


func _finish_job(done: bool) -> void:
	_active = false
	_cooldown = COOLDOWN
	if is_instance_valid(_target):
		_target.queue_free()
	_target = null
	if done:
		CombatSystem.add_money(PAY)
		get_tree().call_group("hud", "show_toast", tr("hud_job_done") % PAY)
	else:
		get_tree().call_group("hud", "show_toast", tr("hud_job_failed"))


func _spots() -> Array:
	return [
		Vector3(-13.0, 0.0, -4.0),
		Vector3(12.0, 0.0, 4.0),
		Vector3(0.0, 0.0, 14.5),
	]


func _make_target(pos: Vector3) -> Node3D:
	var beacon := Node3D.new()
	beacon.name = "JobTarget"
	beacon.add_to_group("job_target")

	var pillar := CylinderMesh.new()
	pillar.top_radius = 1.5
	pillar.bottom_radius = 1.5
	pillar.height = 10.0
	pillar.radial_segments = 18
	pillar.cap_top = false
	pillar.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = pillar
	beam.position.y = 5.0
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(0.55, 1.0, 0.7, 0.13)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.material_override = beam_mat
	beacon.add_child(beam)

	var ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.3
	disc.bottom_radius = 2.3
	disc.height = 0.06
	disc.radial_segments = 22
	ring.mesh = disc
	ring.position.y = 0.06
	ring.material_override = CharacterRig.material(Color(0.5, 0.92, 0.62))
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


# --- Model (primitives, like everything else) ------------------------------------

func _build_model() -> void:
	_box(Vector3(2.0, 0.1, 0.6), Vector3(0.0, 0.05, 0.0), Color(0.42, 0.36, 0.28))
	for x in [-0.85, 0.85]:
		_box(Vector3(0.12, 1.9, 0.12), Vector3(x, 0.95, 0.0), Color(0.36, 0.27, 0.18))
	_box(Vector3(2.0, 1.1, 0.1), Vector3(0.0, 1.55, 0.0), Color(0.5, 0.38, 0.24))
	_box(Vector3(1.7, 0.85, 0.04), Vector3(0.0, 1.55, 0.07), Color(0.95, 0.93, 0.84))
	_box(Vector3(2.2, 0.12, 0.5), Vector3(0.0, 2.2, 0.0), Color(0.3, 0.34, 0.28))
	var label := Label3D.new()
	label.text = tr("job_sign")
	label.font_size = 56
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = Color(0.2, 0.18, 0.14)
	label.position = Vector3(0.0, 2.35, 0.06)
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
