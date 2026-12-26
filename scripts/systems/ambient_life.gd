class_name AmbientLife
extends Node3D
## AmbientLife — the city is never still (Phase 22).
##
## Gulls over the river and crows over the rooftops: a dozen birds in loose
## circles, each with its own radius, height, speed and flap. They come out
## in daylight and vanish when the weather turns (nobody flies in a storm),
## which is what makes the sky feel like it belongs to a world rather than a
## level.
##
## They are pure decoration — the tests only count them and watch one move.

const BIRD_COUNT := 12
const MIN_RADIUS := 9.0
const MAX_RADIUS := 26.0
const MIN_HEIGHT := 11.0
const MAX_HEIGHT := 22.0
const MIN_SPEED := 0.35
const MAX_SPEED := 0.8
const FLAP_SPEED := 7.0

var _birds: Array = []
var _weather: WeatherSystem = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("ambient_life")
	_rng.randomize()
	_spawn_flock()


func configure(weather: WeatherSystem) -> void:
	_weather = weather


func set_chapter(_chapter_id: String) -> void:
	# The flock is the same in every year; only the weather hides it.
	_update_visibility()


func bird_count() -> int:
	var total := 0
	for entry in _birds:
		var node := _bird_node(entry)
		if node != null:
			total += 1
	return total


func set_visible_for_weather(visible_now: bool) -> void:
	for entry in _birds:
		var node := _bird_node(entry)
		if node != null:
			node.visible = visible_now


## Each flock entry is a dictionary; this is the only way to the node.
func _bird_node(entry: Variant) -> Node3D:
	if not (entry is Dictionary):
		return null
	var node: Variant = (entry as Dictionary).get("node")
	if node is Node3D and is_instance_valid(node):
		return node as Node3D
	return null


func _process(delta: float) -> void:
	_update_visibility()
	for entry in _birds:
		var bird := entry as Dictionary
		var node := _bird_node(entry)
		if node == null:
			continue
		var angle := float(bird.get("angle", 0.0)) + float(bird.get("speed", 0.5)) * delta
		bird["angle"] = angle
		var radius := float(bird.get("radius", 12.0))
		var height := float(bird.get("height", 14.0))
		node.position = Vector3(cos(angle) * radius, height + sin(angle * 2.1) * 0.6,
			sin(angle) * radius)
		node.rotation.y = -angle + PI * 0.5
		var wings: Array = bird.get("wings", [])
		var flap := sin(float(Time.get_ticks_msec()) * 0.001 * FLAP_SPEED + angle) * 0.5
		for wing in wings:
			if is_instance_valid(wing):
				(wing as Node3D).rotation.z = flap if int((wing as Node3D).get_meta("side", 0)) > 0 else -flap


func _update_visibility() -> void:
	var rainy := _weather != null and is_instance_valid(_weather) and _weather.is_raining()
	var dim := false
	var clock := get_tree().get_first_node_in_group("time_of_day")
	if clock != null and clock.has_method("night_factor"):
		dim = float(clock.call("night_factor")) > 0.92
	set_visible_for_weather(not rainy and not dim)


func _spawn_flock() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.16, 0.16, 0.18)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in BIRD_COUNT:
		var bird := Node3D.new()
		bird.name = "Bird%d" % i
		bird.add_to_group("bird")
		var body := MeshInstance3D.new()
		var body_mesh := BoxMesh.new()
		body_mesh.size = Vector3(0.16, 0.12, 0.5)
		body.mesh = body_mesh
		body.material_override = material
		bird.add_child(body)
		var wings: Array = []
		for side in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var wing_mesh := BoxMesh.new()
			wing_mesh.size = Vector3(0.55, 0.03, 0.22)
			wing.mesh = wing_mesh
			wing.material_override = material
			wing.position = Vector3(0.3 * float(side), 0.02, 0.0)
			wing.set_meta("side", int(side))
			bird.add_child(wing)
			wings.append(wing)
		add_child(bird)
		_birds.append({
			"node": bird,
			"wings": wings,
			"angle": _rng.randf_range(0.0, TAU),
			"radius": _rng.randf_range(MIN_RADIUS, MAX_RADIUS),
			"height": _rng.randf_range(MIN_HEIGHT, MAX_HEIGHT),
			"speed": _rng.randf_range(MIN_SPEED, MAX_SPEED) * (1.0 if _rng.randf() > 0.3 else -1.0),
		})
