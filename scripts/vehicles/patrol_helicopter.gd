class_name PatrolHelicopter
extends Node3D
## PatrolHelicopter — the 1971 searchlight helicopter (Phase 11).
##
## Hovers above and behind the player, sweeping a spotlight beam over the
## street. While the beam is on you the wanted level never cools down, so
## the only ways out are distance, the garage, or breaking the beam.
## No weapons: it is a spotter, not a gunship.

const HOVER_HEIGHT := 13.0
const FOLLOW_DISTANCE := 9.0
const ROTOR_PERIOD := 0.45
const BEAM_CATCH_DOT := 0.96
const THUMP_RANGE := 70.0
## Phase 17: after dark the beam is brighter and wider, so a night
## blackout really is the worst time to be seen.
const NIGHT_BEAM_BOOST := 0.85
const BASE_BEAM_ENERGY := 7.0

var target: Node3D = null
## True when the beam is actually on the player (read by PursuitDirector).
var is_lit: bool = false

var _rotor: Node3D = null
var _beam_pivot: Node3D = null
var _beam_dir: Vector3 = Vector3(0.0, -1.0, 0.0)
var _time: float = 0.0
var _thump: float = 0.0
var _light: SpotLight3D = null
var _cone_mat: StandardMaterial3D = null
var _night: float = 0.0


func _ready() -> void:
	add_to_group("helicopter")
	_build_body()


func _physics_process(delta: float) -> void:
	_time += delta
	if _rotor != null:
		_rotor.rotation.y += delta * 28.0
	if target == null or not is_instance_valid(target):
		is_lit = false
		return
	_follow(delta)
	_aim_beam(delta)
	_update_night()
	_thump -= delta
	if _thump <= 0.0 and global_position.distance_to(target.global_position) < THUMP_RANGE:
		_thump = ROTOR_PERIOD
		AudioManager.play_rotor()


func _follow(delta: float) -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	var back := Vector3.ZERO
	if to.length() > 0.5:
		back = to.normalized() * FOLLOW_DISTANCE
	var desired: Vector3 = target.global_position - back
	desired.y = target.global_position.y + HOVER_HEIGHT + sin(_time * 1.3) * 0.25
	global_position = global_position.lerp(desired, clampf(delta * 1.5, 0.0, 1.0))


## Read the clock (no direct reference, so the scene stays free of cycles).
func _update_night() -> void:
	var clock := get_tree().get_first_node_in_group("time_of_day")
	_night = 0.0
	if clock != null and clock.has_method("night_factor"):
		_night = clampf(float(clock.call("night_factor")), 0.0, 1.0)
	if _light != null:
		_light.light_energy = BASE_BEAM_ENERGY * (1.0 + NIGHT_BEAM_BOOST * _night)
		_light.spot_angle = 22.0 + 8.0 * _night
	if _cone_mat != null:
		_cone_mat.albedo_color = Color(1.0, 0.96, 0.78, 0.09 + 0.06 * _night)


## 0 by day, 1 at night — exposed for the tests.
func night_factor() -> float:
	return _night


func _aim_beam(delta: float) -> void:
	var aim := target.global_position + Vector3(0.0, 0.8, 0.0)
	var to := aim - global_position
	if to.length() < 0.5:
		return
	var dir := to.normalized()
	# The beam lags behind the target so it visibly sweeps across the street.
	_beam_dir = _beam_dir.lerp(dir, clampf(delta * 2.6, 0.0, 1.0)).normalized()
	if _beam_pivot != null:
		var flat := Vector2(_beam_dir.x, _beam_dir.z).length()
		_beam_pivot.rotation.y = atan2(-_beam_dir.x, -_beam_dir.z)
		_beam_pivot.rotation.x = atan2(_beam_dir.y, maxf(flat, 0.001))
	is_lit = _beam_dir.dot(dir) >= BEAM_CATCH_DOT


# --- Model --------------------------------------------------------------------

func _build_body() -> void:
	var green := Color(0.22, 0.26, 0.2)
	var glass := Color(0.12, 0.16, 0.2)
	_box(Vector3(1.7, 1.1, 3.0), Vector3(0.0, 0.0, 0.0), green)
	_box(Vector3(1.2, 0.72, 1.1), Vector3(0.0, 0.18, 1.1), glass)
	_box(Vector3(0.42, 0.34, 4.0), Vector3(0.0, 0.12, -3.2), green)
	_box(Vector3(0.16, 1.0, 0.5), Vector3(0.0, 0.6, -4.9), green)
	for x in [-0.6, 0.6]:
		_box(Vector3(0.1, 0.1, 2.2), Vector3(x, -0.78, 0.2), Color(0.14, 0.14, 0.15))
		_box(Vector3(0.1, 0.5, 0.1), Vector3(x, -0.55, 0.9), Color(0.14, 0.14, 0.15))
	_box(Vector3(0.14, 0.4, 0.14), Vector3(0.0, 0.72, 0.0), Color(0.15, 0.15, 0.16))

	_rotor = Node3D.new()
	_rotor.position = Vector3(0.0, 0.95, 0.0)
	add_child(_rotor)
	for angle in [0.0, PI * 0.5]:
		var blade := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(6.4, 0.05, 0.22)
		blade.mesh = mesh
		blade.rotation.y = angle
		blade.material_override = CharacterRig.material(Color(0.1, 0.1, 0.11))
		_rotor.add_child(blade)

	# Searchlight: a spotlight plus a translucent cone so the beam reads
	# even without volumetrics.
	_beam_pivot = Node3D.new()
	_beam_pivot.position = Vector3(0.0, -0.5, 0.9)
	add_child(_beam_pivot)

	var light := SpotLight3D.new()
	light.spot_range = 38.0
	light.spot_angle = 22.0
	light.light_energy = 7.0
	light.light_color = Color(1.0, 0.97, 0.86)
	light.shadow_enabled = false
	_beam_pivot.add_child(light)
	_light = light

	var cone := MeshInstance3D.new()
	var cone_mesh := CylinderMesh.new()
	cone_mesh.top_radius = 0.35
	cone_mesh.bottom_radius = 6.0
	cone_mesh.height = 30.0
	cone_mesh.radial_segments = 16
	cone_mesh.cap_top = false
	cone_mesh.cap_bottom = false
	cone.mesh = cone_mesh
	cone.rotation.x = -PI * 0.5
	cone.position = Vector3(0.0, 0.0, -15.0)
	var cone_mat := StandardMaterial3D.new()
	_cone_mat = cone_mat
	cone_mat.albedo_color = Color(1.0, 0.96, 0.78, 0.09)
	cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cone_mat.no_depth_test = false
	cone.material_override = cone_mat
	_beam_pivot.add_child(cone)


func _box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = CharacterRig.material(color)
	add_child(node)
	return node
