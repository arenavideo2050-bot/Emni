class_name BusStop
extends Node3D
## BusStop — the 2024 city bus (Phase 19).
##
## Cheaper than the metro and slower: stand at the shelter, press E, pay
## the conductor and the bus drops you at its pair on the other side of
## the map. The wait is a short scripted pause (`RIDE_TIME`), which is why
## it costs a third of a metro ticket.
##
## Two stops, one script: the shelter you stand at sends you to the other.

const FARE := 10
const RIDE_TIME := 1.2

## Where each end of the route is; index 0 is the market side.
const STOPS := [Vector3(-14.0, 0.0, 3.0), Vector3(15.0, 0.0, -9.0)]

var interact_distance: float = 3.4
var stop_index: int = 0

var _riding: bool = false
var _ride_timer: float = 0.0
var _rider: Node3D = null


func _ready() -> void:
	add_to_group("bus_stop")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	var here := chapter_id == "chapter_2024"
	visible = here
	set_process(here)
	# position, not global_position: the tests instantiate this script on its
	# own, and the global setter needs a tree.
	position = STOPS[clampi(stop_index, 0, STOPS.size() - 1)]
	if here:
		add_to_group("interactable")
	else:
		remove_from_group("interactable")


func get_prompt() -> String:
	if _riding:
		return tr("hud_prompt_bus_wait")
	return tr("hud_prompt_bus") % FARE


func is_riding() -> bool:
	return _riding


## Where the bus will put you down — the other end of the route.
func destination() -> Vector3:
	return STOPS[1] if stop_index == 0 else STOPS[0]


func interact(player: Node3D) -> void:
	if _riding:
		return
	if player.has_method("is_driving") and bool(player.call("is_driving")):
		_toast("hud_bus_on_foot")
		return
	if not CombatSystem.spend_money(FARE):
		_toast("hud_bus_no_money")
		return
	_riding = true
	_ride_timer = RIDE_TIME
	_rider = player
	_toast_amount("hud_bus_paid", FARE)
	AudioManager.play_engine()


func _process(delta: float) -> void:
	if not _riding:
		return
	_ride_timer -= delta
	if _ride_timer > 0.0:
		return
	_riding = false
	if is_instance_valid(_rider):
		var drop := destination()
		drop.y += 0.6
		_rider.global_position = drop
		if is_inside_tree():
			get_tree().call_group("hud", "show_toast", tr("hud_bus_arrive"))
	_rider = null
	AudioManager.play_door()


func _toast(key: String) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key))


func _toast_amount(key: String, amount: int) -> void:
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(key) % amount)


# --- Model (primitives, like everything else) --------------------------------

func _build_model() -> void:
	# Kerb, shelter, bench and the sign on the post.
	_box(Vector3(5.0, 0.12, 3.0), Vector3(0.0, 0.06, 0.0), Color(0.46, 0.46, 0.44))
	_box(Vector3(4.4, 0.12, 2.2), Vector3(0.0, 2.5, -0.2), Color(0.34, 0.42, 0.46))
	for x in [-2.0, 2.0]:
		_box(Vector3(0.12, 2.5, 0.12), Vector3(x, 1.25, 1.0), Color(0.36, 0.38, 0.4))
		_box(Vector3(0.12, 2.5, 0.12), Vector3(x, 1.25, -1.4), Color(0.36, 0.38, 0.4))
	_box(Vector3(3.2, 0.14, 0.6), Vector3(0.0, 0.55, -1.0), Color(0.5, 0.42, 0.3))
	_box(Vector3(0.14, 2.2, 0.14), Vector3(2.4, 1.1, 1.2), Color(0.34, 0.36, 0.38))
	var sign_panel := _box(Vector3(1.2, 0.7, 0.08), Vector3(2.4, 2.3, 1.2), Color(0.9, 0.86, 0.5))
	sign_panel.name = "BusSign"
	var label := Label3D.new()
	label.text = tr("bus_stop_sign")
	label.font_size = 44
	label.pixel_size = 0.005
	label.outline_size = 8
	label.modulate = Color(0.16, 0.14, 0.1)
	label.position = Vector3(2.4, 2.3, 1.26)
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
