class_name CarDealer
extends Node3D
## CarDealer — a small lot next to the garage that sells one car (Phase 11).
##
## Walk up on foot, pay, and a racer appears in the lot: faster than the
## street traffic and a little tougher, so the escape stages and chases
## get easier once you can afford one. Buying again sells you another.

const PRICE := 200
const RACER_SPEED := 16.0
const RACER_HEALTH := 160.0

const VEHICLE_SCENE: PackedScene = preload("res://scenes/vehicles/vehicle.tscn")

var interact_distance: float = 3.4


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("car_dealer")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	if chapter_id == "chapter_1971":
		global_position = Vector3(-13.5, 0.0, 12.0)
	else:
		global_position = Vector3(-13.0, 0.0, 12.0)
	rotation.y = PI * 0.5


func get_prompt() -> String:
	return tr("hud_prompt_buy_car") % PRICE


func interact(player: Node3D) -> void:
	if player.has_method("is_driving") and bool(player.call("is_driving")):
		_toast("hud_buy_car_on_foot")
		return
	if not CombatSystem.spend_money(PRICE):
		_toast("hud_buy_car_no_money")
		return
	var car := _spawn_car()
	# Phase 21: a car bought here is kept in the save and parked on the
	# garage apron when the next chapter loads.
	if car != null and is_inside_tree():
		var garage := get_tree().get_first_node_in_group("owned_garage")
		if garage != null and garage.has_method("park"):
			garage.call("park", car)
	_toast("hud_buy_car_ok")


func _toast(key: String) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key))


func _spawn_car() -> DriveableVehicle:
	var car := VEHICLE_SCENE.instantiate() as DriveableVehicle
	if car == null:
		return null
	car.vehicle_kind = "car"
	car.body_color = Color(randf_range(0.3, 0.9), randf_range(0.3, 0.85), randf_range(0.35, 0.95))
	car.max_speed = RACER_SPEED
	car.max_health = RACER_HEALTH
	add_child(car)
	car.global_position = global_position + Vector3(3.2, 0.35, 0.0)
	car.rotation.y = PI * 0.5
	return car


# --- Model --------------------------------------------------------------------

func _build_model() -> void:
	_box(Vector3(6.0, 0.1, 5.0), Vector3(0.0, 0.05, 0.0), Color(0.28, 0.27, 0.26))
	_box(Vector3(5.4, 0.06, 0.18), Vector3(0.0, 0.12, 1.6), Color(0.9, 0.85, 0.25))
	_box(Vector3(5.4, 0.06, 0.18), Vector3(0.0, 0.12, -1.6), Color(0.9, 0.85, 0.25))
	for z in [-1.0, 1.0]:
		_box(Vector3(0.16, 2.2, 0.16), Vector3(2.3, 1.1, z), Color(0.35, 0.33, 0.3))
	_box(Vector3(0.18, 0.9, 2.4), Vector3(2.3, 2.3, 0.0), Color(0.94, 0.9, 0.74))
	var label := Label3D.new()
	label.text = tr("dealer_sign")
	label.font_size = 64
	label.pixel_size = 0.005
	label.outline_size = 10
	label.modulate = Color(0.16, 0.12, 0.1)
	label.position = Vector3(2.22, 2.3, 0.0)
	label.rotation.y = -PI * 0.5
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
