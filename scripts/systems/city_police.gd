class_name CityPolice
extends Node3D
## CityPolice — the three small authorities of 2024 (Phase 18).
##
## Modern Dhaka is not the 1971 patrol: nobody shoots here. Instead the city
## has paperwork.
##
##   traffic sergeant  — stands at the crossing; roll past over SPEED_LIMIT
##                       and he takes a fine off you
##   mobile court      — parked on the footpath; turn up in a hot car and the
##                       magistrate impounds it, fines you and sends you home
##   corporation mike  — the loudspeaker the player can use (press E) for a
##                       public announcement
##
## Everything is polite, cheap and quietly annoying — the 2024 version of a
## wanted level. Only active in the 2024 chapter.

const SPEED_LIMIT := 40
const SPEED_FINE := 30
const COURT_FINE := 50
const SERGEANT_RADIUS := 9.0
const COURT_RADIUS := 7.0
const RED_LIGHT_FINE := 20
const RED_LIGHT_COOLDOWN := 10.0
const RED_LIGHT_SPEED := 3.0
const SPEED_COOLDOWN := 12.0
const COURT_COOLDOWN := 20.0
const MIKE_COOLDOWN := 5.0

const SERGEANT_POS := Vector3(5.5, 0.0, 3.5)
const COURT_POS := Vector3(-7.5, 0.0, -3.0)
const MIKE_POS := Vector3(3.6, 0.0, 9.2)

var interact_distance: float = 3.0

var _on_duty: bool = false
var _speed_cooldown: float = 0.0
var _court_cooldown: float = 0.0
var _mike_cooldown: float = 0.0
var _red_cooldown: float = 0.0
var _fines: int = 0


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("city_police")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	_on_duty = chapter_id == "chapter_2024"
	visible = _on_duty
	set_process(_on_duty)
	# position, not global_position: the tests instantiate this script on its
	# own, and the global setter needs a tree.
	position = MIKE_POS
	if _on_duty:
		add_to_group("interactable")
	else:
		remove_from_group("interactable")


func get_prompt() -> String:
	return tr("hud_prompt_mike")


func is_on_duty() -> bool:
	return _on_duty


## How many fines this visit has cost the player — exposed for the tests.
func fines() -> int:
	return _fines


func sergeant_position() -> Vector3:
	return SERGEANT_POS


func court_position() -> Vector3:
	return COURT_POS


func mike_position() -> Vector3:
	return MIKE_POS


## The loudspeaker: a free, purely cosmetic announcement.
func interact(_player: Node3D) -> void:
	if _mike_cooldown > 0.0:
		return
	_mike_cooldown = MIKE_COOLDOWN
	_toast("hud_mike_announce")
	AudioManager.play_radio()


func _process(delta: float) -> void:
	_speed_cooldown = maxf(_speed_cooldown - delta, 0.0)
	_court_cooldown = maxf(_court_cooldown - delta, 0.0)
	_mike_cooldown = maxf(_mike_cooldown - delta, 0.0)
	_red_cooldown = maxf(_red_cooldown - delta, 0.0)
	if not _on_duty:
		return
	var player := _player_body()
	if player == null or not player.has_method("current_vehicle"):
		return
	var wheel: Variant = player.call("current_vehicle")
	if not wheel is Node3D or not is_instance_valid(wheel):
		return
	var car := wheel as Node3D
	var kmh := 0
	if car.has_method("kmh"):
		kmh = int(car.call("kmh"))
	# Phase 19: the crossing light. Rolling over the stop line on red is a
	# fine of its own, and it does not need anybody to be watching.
	if _red_cooldown <= 0.0 and kmh > int(RED_LIGHT_SPEED * 3.6):
		var light := _traffic_signal()
		if light != null and bool(light.call("is_red")) \
				and bool(light.call("is_at_stop_line", car.global_position)):
			_red_cooldown = RED_LIGHT_COOLDOWN
			_fine(RED_LIGHT_FINE, "hud_red_light_fine")
			return
	# Speeding past the sergeant.
	if _speed_cooldown <= 0.0 and kmh > SPEED_LIMIT \
			and car.global_position.distance_to(SERGEANT_POS) <= SERGEANT_RADIUS:
		_fine(SPEED_FINE, "hud_sergeant_fine")
		return
	# Hot car at the mobile court: impounded, fined and sent home.
	if _court_cooldown <= 0.0 and car.global_position.distance_to(COURT_POS) <= COURT_RADIUS:
		var pursuit := get_tree().get_first_node_in_group("pursuit")
		if pursuit != null and int(pursuit.get("wanted_level")) > 0:
			_detain(player, car)


func _fine(amount: int, key: String) -> void:
	_speed_cooldown = SPEED_COOLDOWN
	if not CombatSystem.spend_money(amount):
		_toast("hud_city_no_money")
		return
	_fines += 1
	_toast_amount(key, amount)


func _detain(player: Node3D, car: Node3D) -> void:
	_court_cooldown = COURT_COOLDOWN
	_fines += 1
	if car.has_method("exit"):
		car.call("exit")
	CombatSystem.spend_money(COURT_FINE)
	player.global_position = ChapterManager.get_spawn_position()
	var pursuit := get_tree().get_first_node_in_group("pursuit")
	if pursuit != null and pursuit.has_method("clear"):
		pursuit.call("clear")
	_toast_amount("hud_court_fine", COURT_FINE)


func _traffic_signal() -> Node3D:
	if not is_inside_tree():
		return null
	for node in get_tree().get_nodes_in_group("traffic_signal"):
		var body := node as Node3D
		if body != null and is_instance_valid(body):
			return body
	return null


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
	# The mike stand at the node's own position.
	_add_cylinder(Vector3(0.0, 0.0, 0.0), 0.08, 1.5, Color(0.3, 0.32, 0.34))
	_box(Vector3(0.34, 0.26, 0.34), Vector3(0.0, 1.6, 0.0), Color(0.14, 0.16, 0.18))
	_box(Vector3(0.9, 0.5, 0.4), Vector3(0.0, 1.95, 0.0), Color(0.86, 0.84, 0.76))
	# Horn speakers on the pole above.
	for y in [2.2, 2.6]:
		_box(Vector3(0.5, 0.34, 0.34), Vector3(0.0, y, 0.0), Color(0.72, 0.7, 0.64))
	# The sergeant's booth at the crossing.
	_box(Vector3(1.6, 0.1, 1.6), SERGEANT_POS - MIKE_POS + Vector3(0.0, 0.05, 0.0),
		Color(0.28, 0.3, 0.32))
	_box(Vector3(1.6, 0.9, 0.2), SERGEANT_POS - MIKE_POS + Vector3(0.0, 0.45, -0.7),
		Color(0.92, 0.9, 0.82))
	# The mobile court: a little green desk under an awning.
	var court := COURT_POS - MIKE_POS
	_box(Vector3(2.4, 0.12, 1.4), court + Vector3(0.0, 0.75, 0.0), Color(0.32, 0.4, 0.3))
	_box(Vector3(2.4, 0.1, 1.4), court + Vector3(0.0, 0.05, 0.0), Color(0.5, 0.5, 0.46))
	for x in [-1.0, 1.0]:
		_box(Vector3(0.08, 1.9, 0.08), court + Vector3(x, 1.0, -0.6), Color(0.4, 0.4, 0.38))
	_box(Vector3(2.6, 0.1, 1.8), court + Vector3(0.0, 2.0, -0.2), Color(0.24, 0.36, 0.3))
	_box(Vector3(0.6, 0.3, 0.06), court + Vector3(0.0, 1.1, 0.5), Color(0.95, 0.93, 0.86))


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
