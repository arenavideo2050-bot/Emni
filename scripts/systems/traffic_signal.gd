class_name TrafficSignal
extends Node3D
## TrafficSignal — the 2024 crossing light (Phase 19).
##
## A plain three-lamp signal on a pole at the junction. Nobody in the game
## is forced to obey it, but the traffic sergeant is: cross the stop line
## while the lamp is red and the fine comes out of your pocket.
##
## The cycle is green → yellow → red → green, and the state is public
## (`phase()`) so both the lamps and the sergeant read the same truth.

const GREEN_SECONDS := 9.0
const YELLOW_SECONDS := 2.0
const RED_SECONDS := 9.0
## How close the car has to be to the pole to count as "crossing".
const STOP_LINE := 5.5

const GREEN_COLOR := Color(0.2, 0.85, 0.35)
const YELLOW_COLOR := Color(0.95, 0.78, 0.2)
const RED_COLOR := Color(0.9, 0.2, 0.18)
const OFF_COLOR := Color(0.16, 0.17, 0.18)

var _time: float = 0.0
var _lamps: Array = []


func _ready() -> void:
	add_to_group("traffic_signal")
	_build_model()


func set_chapter(chapter_id: String) -> void:
	var here := chapter_id == "chapter_2024"
	visible = here
	set_process(here)
	position = Vector3(9.0, 0.0, 2.0)


## "green", "yellow" or "red".
func phase() -> String:
	var total := GREEN_SECONDS + YELLOW_SECONDS + RED_SECONDS
	var t := fmod(_time, total)
	if t < GREEN_SECONDS:
		return "green"
	if t < GREEN_SECONDS + YELLOW_SECONDS:
		return "yellow"
	return "red"


func is_red() -> bool:
	return phase() == "red"


## Seconds left on the current lamp — for a HUD hint or the tests.
func phase_time_left() -> float:
	var total := GREEN_SECONDS + YELLOW_SECONDS + RED_SECONDS
	var t := fmod(_time, total)
	match phase():
		"green":
			return GREEN_SECONDS - t
		"yellow":
			return GREEN_SECONDS + YELLOW_SECONDS - t
		_:
			return total - t


## Jump the clock, so a test (or a scripted moment) can pick the lamp.
func force_phase(name: String) -> void:
	match name:
		"green":
			_time = 0.0
		"yellow":
			_time = GREEN_SECONDS + 0.1
		_:
			_time = GREEN_SECONDS + YELLOW_SECONDS + 0.1
	_refresh_lamps()


## True when a car at `pos` is at the stop line — used by CityPolice.
func is_at_stop_line(pos: Vector3) -> bool:
	# `position`, not `global_position`: the tests instantiate this script on
	# its own, and the global getter needs a tree. The signal hangs off the
	# game root, which never moves, so the two are the same in play.
	var flat := Vector3(pos.x, 0.0, pos.z)
	return flat.distance_to(Vector3(position.x, 0.0, position.z)) <= STOP_LINE


func _process(delta: float) -> void:
	_time += delta
	_refresh_lamps()


func _refresh_lamps() -> void:
	if _lamps.size() != 3:
		return
	var state := phase()
	(_lamps[0] as MeshInstance3D).material_override = CharacterRig.material(
		GREEN_COLOR if state == "green" else OFF_COLOR)
	(_lamps[1] as MeshInstance3D).material_override = CharacterRig.material(
		YELLOW_COLOR if state == "yellow" else OFF_COLOR)
	(_lamps[2] as MeshInstance3D).material_override = CharacterRig.material(
		RED_COLOR if state == "red" else OFF_COLOR)


# --- Model (primitives, like everything else) --------------------------------

func _build_model() -> void:
	_add_cylinder(Vector3(0.0, 0.0, 0.0), 0.12, 3.4, Color(0.32, 0.34, 0.36))
	_box(Vector3(0.5, 1.4, 0.42), Vector3(0.0, 3.1, 0.0), Color(0.2, 0.21, 0.22))
	for i in 3:
		var lamp := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.16
		mesh.height = 0.32
		lamp.mesh = mesh
		lamp.position = Vector3(0.0, 3.55 - i * 0.42, 0.24)
		lamp.material_override = CharacterRig.material(OFF_COLOR)
		add_child(lamp)
		_lamps.append(lamp)
	_refresh_lamps()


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
