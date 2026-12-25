class_name CarTheft
extends Node3D
## CarTheft — the three-step car run (Phase 18).
##
## The yard behind the garage does not only break up cars: it orders them.
## Take an order here, walk to the impound lot where the police leave seized
## cars, drive one back, and the fence pays properly. Three steps, three
## toasts, no menu:
##
##   idle    -> press E at the fence: an order is placed, a beacon marks the
##              impound car
##   fetch   -> get into that car (it counts as stolen the moment you do)
##   deliver -> roll it into the yard: the plates are swapped and you are paid
##
## The job survives being shot at: the beacon stays on the impound car and
## the yard takes the car even if the player had to walk away and come back.

const PAYOUT := 260
const YARD_RADIUS := 8.0
const COOLDOWN := 20.0
const IMPOUND := Vector3(21.0, 0.0, -6.0)
const FENCE := Vector3(13.0, 0.0, 17.5)

const VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicles/vehicle.tscn")

var interact_distance: float = 3.6

var _stage: String = "idle"
var _car: Node3D = null
var _beacon: Node3D = null
var _cooldown: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("car_theft")
	_build_model()


func set_chapter(_chapter_id: String) -> void:
	# The fence works in every chapter; only its surroundings change.
	position = FENCE
	rotation.y = PI


func get_prompt() -> String:
	if _stage == "idle":
		return tr("hud_prompt_theft") % PAYOUT
	return tr("hud_prompt_theft_wait")


## "idle", "fetch" or "deliver" — exposed for the tests.
func stage() -> String:
	return _stage


func is_active() -> bool:
	return _stage != "idle"


func interact(_player: Node3D) -> void:
	if _stage == "idle":
		if _cooldown > 0.0:
			return
		_accept_order()
		return
	# An order is open: if the car is already in the yard it is taken on the
	# next physics frame, otherwise the fence says what is missing.
	if not _car_in_yard():
		_toast("hud_theft_no_car")


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if _stage == "idle":
		return
	if not is_instance_valid(_car):
		_car = null
		return
	if _car_in_yard():
		_finish("hud_theft_paid")


func _accept_order() -> void:
	_stage = "fetch"
	_spawn_impound_car()
	_toast_amount("hud_theft_accepted", PAYOUT)


func _spawn_impound_car() -> void:
	var car := VEHICLE_SCENE.instantiate() as DriveableVehicle
	if car == null:
		return
	car.vehicle_kind = "car"
	car.body_color = Color(0.2, 0.24, 0.3)
	car.stolen = true
	car.max_speed = 15.0
	car.name = "ImpoundCar"
	car.add_to_group("theft_car")
	var parent := get_parent()
	if parent == null:
		parent = self
	parent.add_child(car)
	car.global_position = IMPOUND
	_car = car
	_beacon = _make_beacon(IMPOUND)


func _car_in_yard() -> bool:
	if not is_instance_valid(_car):
		return false
	if global_position.distance_to(_car.global_position) > YARD_RADIUS:
		return false
	if _stage == "fetch":
		_stage = "deliver"
		_toast("hud_theft_loaded")
	return true


func _finish(toast_key: String) -> void:
	var player := _player_body()
	if player != null and player.has_method("is_driving") and bool(player.call("is_driving")) \
			and player.call("current_vehicle") == _car and _car.has_method("exit"):
		_car.call("exit")
	if is_instance_valid(_car):
		_car.queue_free()
	_car = null
	if is_instance_valid(_beacon):
		_beacon.queue_free()
	_beacon = null
	_stage = "idle"
	_cooldown = COOLDOWN
	CombatSystem.add_money(PAYOUT)
	var pursuit := get_tree().get_first_node_in_group("pursuit")
	if pursuit != null and pursuit.has_method("clear"):
		pursuit.call("clear")
	_toast_amount(toast_key, PAYOUT)


func _make_beacon(pos: Vector3) -> Node3D:
	var beacon := Node3D.new()
	beacon.name = "TheftBeacon"
	beacon.add_to_group("theft_beacon")
	var pillar := CylinderMesh.new()
	pillar.top_radius = 1.2
	pillar.bottom_radius = 1.2
	pillar.height = 8.0
	pillar.radial_segments = 16
	pillar.cap_top = false
	pillar.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = pillar
	beam.position.y = 4.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.45, 0.35, 0.16)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.material_override = mat
	beacon.add_child(beam)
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


func _toast_amount(key: String, amount: int) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key) % amount)


# --- Model (primitives, like everything else) --------------------------------

func _build_model() -> void:
	# A workshop door, crates of parts and a chalk board with the price.
	_box(Vector3(6.0, 0.1, 5.0), Vector3(0.0, 0.05, 0.0), Color(0.3, 0.29, 0.27))
	_box(Vector3(6.0, 3.0, 0.24), Vector3(0.0, 1.5, -2.4), Color(0.34, 0.33, 0.3))
	_box(Vector3(2.6, 2.4, 0.12), Vector3(0.0, 1.2, -2.25), Color(0.24, 0.25, 0.27))
	for x in [-2.8, 2.8]:
		_box(Vector3(0.24, 3.0, 5.0), Vector3(x, 1.5, 0.0), Color(0.38, 0.36, 0.32))
	_box(Vector3(6.4, 0.2, 5.4), Vector3(0.0, 3.1, 0.0), Color(0.22, 0.22, 0.21))
	for i in 3:
		_box(Vector3(0.7, 0.7, 0.7), Vector3(-2.0 + i * 0.85, 0.35, 1.6),
			Color(0.5, 0.42, 0.28).darkened(i * 0.05))
	var label := Label3D.new()
	label.text = tr("theft_sign")
	label.font_size = 60
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = Color(0.92, 0.88, 0.74)
	label.position = Vector3(0.0, 2.62, 2.7)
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
