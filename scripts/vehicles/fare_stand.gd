class_name FareStand
extends Node3D
## FareStand — a roadside stand that hands you paid fares (Phase 12).
##
## No menu: park beside the stand, come to a stop and a passenger climbs
## in. A gold beam marks the drop-off; reach it before the clock runs out
## and the fare pays in taka. If the passenger waits too long they get out.

const PICKUP_RADIUS := 5.5
const DROP_RADIUS := 5.0
const DWELL := 1.0
const TIME_LIMIT := 80.0
const PAY := 120
const COOLDOWN := 5.0
const STOP_SPEED := 2.5

var interact_distance: float = 3.2

var _chapter: String = "chapter_1952"
var _dwell: float = 0.0
var _cooldown: float = 0.0
var _active: bool = false
var _time_left: float = 0.0
var _drop: Node3D


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("fare_stand")
	_build_model()


## Placed by Game once the chapter is known.
func set_chapter(chapter_id: String) -> void:
	_chapter = chapter_id
	if chapter_id == "chapter_1971":
		global_position = Vector3(-6.5, 0.0, 14.0)
	else:
		global_position = Vector3(-6.5, 0.0, 11.5)
	rotation.y = PI * 0.5


func get_prompt() -> String:
	return tr("hud_prompt_fare")


## On foot the stand only explains what it needs.
func interact(_player: Node3D) -> void:
	_toast("hud_fare_need_car")


func is_fare_active() -> bool:
	return _active


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _active:
		_tick_fare(delta)
		return
	if _cooldown > 0.0:
		return
	var player := _player_body()
	var car := _vehicle_of(player)
	if car == null:
		_dwell = 0.0
		return
	if global_position.distance_to(car.global_position) > PICKUP_RADIUS:
		_dwell = 0.0
		return
	if _speed_of(car) > STOP_SPEED:
		_dwell = 0.0
		return
	_dwell += delta
	if _dwell >= DWELL:
		_begin_fare()


# --- The fare -----------------------------------------------------------------

func _tick_fare(delta: float) -> void:
	_time_left = maxf(_time_left - delta, 0.0)
	var car := _vehicle_of(_player_body())
	if car != null and is_instance_valid(_drop):
		if car.global_position.distance_to(_drop.global_position) <= DROP_RADIUS:
			_finish_fare(true)
			return
	if _time_left <= 0.0:
		_finish_fare(false)


func _begin_fare() -> void:
	_active = true
	_dwell = 0.0
	_time_left = TIME_LIMIT
	var points := _drop_points()
	var spot: Vector3 = points[randi() % points.size()]
	_drop = _make_drop(spot)
	get_tree().call_group("hud", "show_toast",
		tr("hud_fare_started") % [int(TIME_LIMIT), PAY])


func _finish_fare(paid: bool) -> void:
	_active = false
	_time_left = 0.0
	_cooldown = COOLDOWN
	if is_instance_valid(_drop):
		_drop.queue_free()
	_drop = null
	if paid:
		CombatSystem.add_money(PAY)
		get_tree().call_group("hud", "show_toast", tr("hud_fare_paid") % PAY)
	else:
		get_tree().call_group("hud", "show_toast", tr("hud_fare_failed"))


func _drop_points() -> Array:
	if _chapter == "chapter_1971":
		return [
			Vector3(0.0, 0.0, -20.0),
			Vector3(13.0, 0.0, 4.0),
			Vector3(-13.0, 0.0, 4.0),
		]
	return [
		Vector3(0.0, 0.0, -22.0),
		Vector3(14.0, 0.0, 4.0),
		Vector3(-22.0, 0.0, 4.0),
	]


func _make_drop(pos: Vector3) -> Node3D:
	var drop := Node3D.new()
	drop.name = "FareDrop"
	drop.add_to_group("fare_drop")

	var pillar := CylinderMesh.new()
	pillar.top_radius = 1.7
	pillar.bottom_radius = 1.7
	pillar.height = 12.0
	pillar.radial_segments = 20
	pillar.cap_top = false
	pillar.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = pillar
	beam.position.y = 6.0
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(1.0, 0.86, 0.34, 0.14)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.material_override = beam_mat
	drop.add_child(beam)

	var disc := CylinderMesh.new()
	disc.top_radius = 2.6
	disc.bottom_radius = 2.6
	disc.height = 0.06
	disc.radial_segments = 24
	var ring := MeshInstance3D.new()
	ring.mesh = disc
	ring.position.y = 0.06
	ring.material_override = CharacterRig.material(Color(0.96, 0.8, 0.28))
	drop.add_child(ring)

	var label := Label3D.new()
	label.text = tr("fare_drop_label")
	label.font_size = 64
	label.pixel_size = 0.006
	label.outline_size = 10
	label.modulate = Color(1.0, 0.95, 0.72)
	label.position = Vector3(0.0, 3.2, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	drop.add_child(label)

	var parent := get_parent()
	if parent == null:
		return drop
	parent.add_child(drop)
	drop.global_position = pos
	return drop


# --- Helpers -------------------------------------------------------------------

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


# --- Model (primitives, like everything else) -----------------------------------

func _build_model() -> void:
	_box(Vector3(3.6, 0.1, 2.4), Vector3(0.0, 0.05, 0.0), Color(0.55, 0.5, 0.44))
	_box(Vector3(3.2, 1.0, 0.7), Vector3(0.0, 0.55, 0.3), Color(0.62, 0.48, 0.3))
	_box(Vector3(3.2, 0.08, 0.86), Vector3(0.0, 1.1, 0.3), Color(0.42, 0.34, 0.24))
	for x in [-1.5, 1.5]:
		for z in [-0.9, 1.2]:
			_box(Vector3(0.1, 2.3, 0.1), Vector3(x, 1.15, z), Color(0.4, 0.3, 0.2))
	_box(Vector3(3.6, 0.06, 2.7), Vector3(0.0, 2.34, 0.15), Color(0.5, 0.52, 0.55))
	_box(Vector3(2.2, 0.7, 0.12), Vector3(0.0, 2.75, -1.15), Color(0.95, 0.9, 0.74))
	var label := Label3D.new()
	label.text = tr("fare_sign")
	label.font_size = 64
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = Color(0.14, 0.1, 0.08)
	label.position = Vector3(0.0, 2.75, -1.09)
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
