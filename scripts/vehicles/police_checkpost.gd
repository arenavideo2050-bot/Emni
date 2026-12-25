class_name PoliceCheckpost
extends Node3D
## PoliceCheckpost — a roadside checkpost with a striped barrier (Phase 15).
##
## Roll through with a clean record and the arm is up. Turn up wanted and
## the constable radios it in — one more star — and blowing past the arm
## at speed does the same. Stopping clean gets a wave through; stopping
## hot gets you called in.

const TRIGGER_RADIUS := 9.0
const STOP_SPEED := 2.0
const RUN_SPEED := 5.5
const INSPECT_TIME := 1.4
const COOLDOWN := 8.0
const ARM_LIFT := 78.0
## Phase 19: show your papers on foot and the arm goes up for a while, even
## for a car the constable would otherwise call in — but not for a hot one.
const PAPER_GRACE := 12.0
const PAPER_MAX_HEAT := 1

var interact_distance: float = 3.2

var _arm: Node3D
var _open: bool = true
var _stop_timer: float = 0.0
var _cooldown: float = 0.0
var _hint_timer: float = 0.0
var _paper_timer: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("checkpost")
	_build_model()


## Placed by Game once the chapter is known.
func set_chapter(chapter_id: String) -> void:
	if chapter_id == "chapter_1971":
		global_position = Vector3(0.0, 0.0, 16.5)
	else:
		global_position = Vector3(0.0, 0.0, 14.5)


func get_prompt() -> String:
	return tr("hud_prompt_checkpost")


func is_barrier_open() -> bool:
	return _open


## On foot: show the papers. Clean or merely suspicious (one star) gets the
## arm up for PAPER_GRACE seconds; hotter than that and the constable is not
## interested in paper.
func interact(_player: Node3D) -> void:
	var director := get_tree().get_first_node_in_group("pursuit")
	var wanted := 0
	if director != null:
		wanted = int(director.get("wanted_level"))
	if wanted > PAPER_MAX_HEAT:
		_toast("hud_checkpost_papers_refused")
		return
	_open = true
	_paper_timer = PAPER_GRACE
	_toast("hud_checkpost_papers")
	AudioManager.play_pickup()


## Seconds of paper-pass left — exposed for the tests.
func paper_grace() -> float:
	return _paper_timer


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_hint_timer = maxf(_hint_timer - delta, 0.0)
	_paper_timer = maxf(_paper_timer - delta, 0.0)
	_animate_arm(delta)

	var director := get_tree().get_first_node_in_group("pursuit")
	var wanted := 0
	if director != null:
		wanted = int(director.get("wanted_level"))

	var car := _vehicle_of(_player_body())
	if car == null:
		_stop_timer = 0.0
		_open = true
		return
	var distance := global_position.distance_to(car.global_position)
	if distance > TRIGGER_RADIUS:
		_stop_timer = 0.0
		_open = true
		return

	var speed := _speed_of(car)
	if speed > STOP_SPEED:
		_stop_timer = 0.0
		_open = wanted == 0 or _paper_timer > 0.0
		if wanted > 0 and speed > RUN_SPEED:
			_radio_it_in(director)
		return

	# Stopped inside the zone: the constable walks over for a look. A
	# hand-shown paper-pass keeps the arm up while it lasts.
	_open = wanted == 0 or _paper_timer > 0.0
	_stop_timer += delta
	if _stop_timer < INSPECT_TIME:
		return
	_stop_timer = INSPECT_TIME
	if wanted > 0:
		_radio_it_in(director)
	elif _hint_timer <= 0.0:
		_hint_timer = COOLDOWN
		_toast("hud_checkpost_clear")


func _radio_it_in(director: Node) -> void:
	if _cooldown > 0.0 or director == null or not director.has_method("raise_heat"):
		return
	_cooldown = COOLDOWN
	director.call("raise_heat", 1)
	_toast("hud_checkpost_hot")


func _animate_arm(delta: float) -> void:
	if _arm == null:
		return
	var target := deg_to_rad(ARM_LIFT) if _open else 0.0
	_arm.rotation.z = lerpf(_arm.rotation.z, target, clampf(delta * 3.5, 0.0, 1.0))


func _toast(key: String) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key))


func _player_body() -> Node3D:
	for node in get_tree().get_nodes_in_group("player"):
		var body := node as Node3D
		if body != null:
			return body
	return null


func _vehicle_of(player: Node3D) -> Node3D:
	if player == null or not player.has_method("current_vehicle"):
		return null
	var wheel: Variant = player.call("current_vehicle")
	if wheel is Node3D and is_instance_valid(wheel):
		return wheel as Node3D
	return null


func _speed_of(car: Node3D) -> float:
	if car.has_method("kmh"):
		return absf(float(car.call("kmh"))) / 3.6
	var raw: Variant = car.get("speed")
	return absf(float(raw)) if raw is float or raw is int else 0.0


# --- Model (primitives, like everything else) ------------------------------------

func _build_model() -> void:
	# Booth on the kerb.
	_box(Vector3(1.6, 0.1, 1.6), Vector3(3.7, 0.05, 0.0), Color(0.5, 0.48, 0.44))
	_box(Vector3(1.4, 2.0, 1.4), Vector3(3.7, 1.0, 0.0), Color(0.86, 0.84, 0.76))
	_box(Vector3(1.7, 0.14, 1.7), Vector3(3.7, 2.1, 0.0), Color(0.4, 0.38, 0.34))
	_box(Vector3(0.5, 0.7, 0.06), Vector3(3.7, 1.5, 0.71), Color(0.25, 0.32, 0.4))
	# Sign on the booth.
	_box(Vector3(1.5, 0.5, 0.08), Vector3(3.7, 2.5, 0.0), Color(0.94, 0.9, 0.74))
	var label := Label3D.new()
	label.text = tr("checkpost_sign")
	label.font_size = 56
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = Color(0.16, 0.12, 0.1)
	label.position = Vector3(3.7, 2.5, 0.07)
	add_child(label)
	# Barrier post and the striped arm on a pivot.
	_box(Vector3(0.28, 1.5, 0.28), Vector3(-3.2, 0.75, 0.0), Color(0.4, 0.4, 0.42))
	_arm = Node3D.new()
	_arm.position = Vector3(-3.2, 1.35, 0.0)
	add_child(_arm)
	for i in 4:
		var segment := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(1.45, 0.16, 0.16)
		segment.mesh = mesh
		segment.position = Vector3(0.72 + i * 1.45, 0.0, 0.0)
		segment.material_override = CharacterRig.material(
			Color(0.82, 0.2, 0.18) if i % 2 == 0 else Color(0.94, 0.93, 0.9))
		_arm.add_child(segment)
	_arm.rotation.z = deg_to_rad(ARM_LIFT)


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node
