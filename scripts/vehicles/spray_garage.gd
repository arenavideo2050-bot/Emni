class_name SprayGarage
extends Node3D
## SprayGarage — drive-in garage (Phase 10).
##
## Bring a car inside and it is repainted, repaired and the patrol is
## called off, for a fee. The service is automatic: the zone checks for a
## driven vehicle every physics frame, so you just drive in (no menu, no
## "press E"). Walking in on foot only gets you an explanation.

const PRICE := 60
const SERVICE_RADIUS := 4.6
const COOLDOWN := 6.0
## Phase 17: while you are out of the car, E in the bay fits one tier of an
## upgrade. Order is deliberate: grip, then power, then armour.
const UPGRADE_PRICE := 120
const UPGRADE_ORDER := ["tires", "engine", "armor"]

var interact_distance: float = 4.6

var _cooldown: float = 0.0
var _message_timer: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("spray_garage")
	_build_model()


## Placed by Game once the chapter is known.
func set_chapter(chapter_id: String) -> void:
	if chapter_id == "chapter_1971":
		global_position = Vector3(-10.5, 0.0, 8.0)
	else:
		global_position = Vector3(-9.5, 0.0, 16.5)
	rotation.y = PI * 0.5


func get_prompt() -> String:
	return tr("hud_prompt_spray") % PRICE


## On foot the garage fits one upgrade to whatever car is in the bay; with
## no car in reach it only explains what it needs.
func interact(_player: Node3D) -> void:
	var car := _nearest_vehicle()
	if car == null:
		get_tree().call_group("hud", "show_toast", tr("hud_spray_need_car"))
		return
	var kind := _next_upgrade(car)
	if kind == "":
		get_tree().call_group("hud", "show_toast", tr("hud_upgrade_max"))
		return
	if not CombatSystem.spend_money(UPGRADE_PRICE):
		get_tree().call_group("hud", "show_toast", tr("hud_upgrade_no_money"))
		return
	if car.has_method("apply_upgrade"):
		car.call("apply_upgrade", kind)
	if car.has_method("repaint"):
		car.call("repaint", car.get("body_color"))
	get_tree().call_group("hud", "show_toast", tr("hud_upgrade_bought") % UPGRADE_PRICE)


## First tier in UPGRADE_ORDER the car has not maxed out yet ("" if none).
func _next_upgrade(car: Node3D) -> String:
	for kind in UPGRADE_ORDER:
		var level := 0
		if car.has_method("upgrade_level"):
			level = int(car.call("upgrade_level", kind))
		if level < DriveableVehicle.UPGRADE_TIERS:
			return str(kind)
	return ""


## Any car parked in the service bay, driver or not.
func _nearest_vehicle() -> Node3D:
	var best: Node3D = null
	var best_dist := INF
	for node in get_tree().get_nodes_in_group("vehicle"):
		var vehicle := node as Node3D
		if vehicle == null or not is_instance_valid(vehicle):
			continue
		var dist := global_position.distance_to(vehicle.global_position)
		if dist <= SERVICE_RADIUS and dist < best_dist:
			best = vehicle
			best_dist = dist
	return best


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_message_timer = maxf(_message_timer - delta, 0.0)
	if _cooldown > 0.0:
		return
	var player := _player_body()
	if player == null:
		return
	var vehicle := _vehicle_of(player)
	if vehicle == null:
		return
	if global_position.distance_to(vehicle.global_position) > SERVICE_RADIUS:
		return
	_service(vehicle)


func _service(vehicle: Node3D) -> void:
	if not CombatSystem.spend_money(PRICE):
		# Broke? Say it once, then stay quiet until the player earns some.
		if _message_timer <= 0.0:
			_message_timer = 5.0
			get_tree().call_group("hud", "show_toast", tr("hud_spray_no_money"))
		return
	_cooldown = COOLDOWN
	if vehicle.has_method("repaint"):
		vehicle.call("repaint")
	var director := get_tree().get_first_node_in_group("pursuit")
	if director != null and director.has_method("clear"):
		director.call("clear")
	get_tree().call_group("hud", "show_toast", tr("hud_spray_done"))


func _player_body() -> Node3D:
	for node in get_tree().get_nodes_in_group("player"):
		var body := node as Node3D
		if body != null:
			return body
	return null


func _vehicle_of(player: Node3D) -> Node3D:
	if not player.has_method("current_vehicle"):
		return null
	var wheel: Variant = player.call("current_vehicle")
	if wheel is Node3D and is_instance_valid(wheel):
		return wheel as Node3D
	return null


# --- Model (primitives, like everything else) ---------------------------------

func _build_model() -> void:
	var slab := _box(Vector3(4.2, 0.12, 6.2), Vector3(0.0, 0.06, 0.0), Color(0.32, 0.3, 0.28))
	slab.name = "Slab"
	_box(Vector3(4.2, 2.6, 0.24), Vector3(0.0, 1.3, -3.0), Color(0.45, 0.19, 0.16))
	_box(Vector3(0.24, 2.6, 6.2), Vector3(-2.0, 1.3, 0.0), Color(0.5, 0.22, 0.18))
	_box(Vector3(0.24, 2.6, 6.2), Vector3(2.0, 1.3, 0.0), Color(0.5, 0.22, 0.18))
	_box(Vector3(4.6, 0.2, 6.6), Vector3(0.0, 2.7, 0.0), Color(0.24, 0.23, 0.22))
	# Sign board over the entrance.
	_box(Vector3(3.6, 0.7, 0.16), Vector3(0.0, 3.15, 2.9), Color(0.92, 0.88, 0.72))
	# Striped posts at the mouth of the bay.
	for x in [-1.75, 1.75]:
		_box(Vector3(0.18, 2.4, 0.18), Vector3(x, 1.2, 2.9), Color(0.85, 0.72, 0.2))
	var sign_label := Label3D.new()
	sign_label.text = tr("garage_sign")
	sign_label.font_size = 72
	sign_label.pixel_size = 0.005
	sign_label.outline_size = 10
	sign_label.modulate = Color(0.16, 0.12, 0.1)
	sign_label.position = Vector3(0.0, 3.15, 2.99)
	add_child(sign_label)


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node
