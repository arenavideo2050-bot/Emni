class_name WeatherSystem
extends Node
## WeatherSystem — the sky has moods (Phase 22).
##
## Four states, each a tuple of fog, a light scale and how hard it rains:
## `clear`, `overcast`, `rain`, `storm`. Every chapter starts from its own
## table (1971 gets storms, 2024 gets monsoon downpours) and the weather turns
## over on a timer between MIN and MAX seconds, so no two walks feel alike.
##
## It never writes the sun directly — `TimeOfDay` owns light. Weather hands it
## a `weather_scale` (and a short `flash` for lightning) and only touches fog,
## which the clock does not own. Rain is one CPU particle box that follows the
## player, so the city looks wet without a single shader.

const WEATHERS := {
	"clear": {
		"fog": 0.0035,
		"fog_color": Color(0.93, 0.88, 0.76),
		"scale": 1.0,
		"rain": 0.0,
		"label": "weather_clear",
	},
	"overcast": {
		"fog": 0.010,
		"fog_color": Color(0.74, 0.76, 0.8),
		"scale": 0.74,
		"rain": 0.0,
		"label": "weather_overcast",
	},
	"rain": {
		"fog": 0.014,
		"fog_color": Color(0.63, 0.67, 0.73),
		"scale": 0.58,
		"rain": 0.55,
		"label": "weather_rain",
	},
	"storm": {
		"fog": 0.019,
		"fog_color": Color(0.52, 0.56, 0.64),
		"scale": 0.44,
		"rain": 1.0,
		"label": "weather_storm",
	},
}

const MIN_DURATION := 70.0
const MAX_DURATION := 165.0
const LIGHTNING_PERIOD := 6.5
const FLASH_TIME := 0.18
const FLASH_STRENGTH := 2.2
const RAIN_AREA := 26.0
const RAIN_HEIGHT := 16.0
const RAIN_AMOUNT := 900
## Phase 23: wet tarmac. Grip drops, the ground darkens and shines.
const GRIP := {"clear": 1.0, "overcast": 0.96, "rain": 0.74, "storm": 0.62}
const WET_ROUGHNESS := 0.22
const DRY_ROUGHNESS := 1.0
const WET_METALLIC := 0.28
const WET_TINT := Color(0.72, 0.76, 0.82)

## Which skies a chapter can roll. Weighted by repeating an entry.
const CHAPTER_TABLE := {
	"chapter_1952": ["clear", "clear", "overcast"],
	"chapter_1969": ["clear", "overcast", "overcast"],
	"chapter_1970": ["overcast", "clear", "overcast"],
	"chapter_1971": ["clear", "overcast", "rain", "storm"],
	"chapter_2024": ["clear", "clear", "rain", "storm"],
}

var _weather: String = "clear"
var _chapter: String = "chapter_1952"
var _timer: float = MIN_DURATION
var _flash_left: float = 0.0
var _lightning_timer: float = LIGHTNING_PERIOD
var _env: Environment
var _clock: TimeOfDay
var _player: Node3D
var _rain: CPUParticles3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("weather")
	_rng.randomize()


func configure(env: Environment, clock: TimeOfDay) -> void:
	_env = env
	_clock = clock
	_apply()


func set_chapter(chapter_id: String) -> void:
	_chapter = chapter_id
	_timer = _rng.randf_range(MIN_DURATION, MAX_DURATION)
	# Chapters open on the first entry of their table: 1952 a clear morning,
	# 1971 an evening that may already be raining.
	var table: Array = CHAPTER_TABLE.get(chapter_id, ["clear"])
	set_weather(str(table[0]), false)


## Force a sky. Returns the state that is now in force.
func set_weather(id: String, announce: bool = true) -> String:
	if not WEATHERS.has(id):
		return _weather
	_weather = id
	_flash_left = 0.0
	_lightning_timer = LIGHTNING_PERIOD
	_apply()
	if announce and is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr(str(_config().get("label", "weather_clear"))))
	return _weather


func current_weather() -> String:
	return _weather


func weather_ids() -> Array:
	return WEATHERS.keys()


func is_raining() -> bool:
	return float(_config().get("rain", 0.0)) > 0.0


func is_storm() -> bool:
	return _weather == "storm"


## The multiplier the sky puts on the sun — the tests read this.
func weather_scale() -> float:
	return float(_config().get("scale", 1.0))


func configuration_for(id: String) -> Dictionary:
	if WEATHERS.has(id):
		return WEATHERS[id]
	return WEATHERS["clear"]


func rain_amount() -> float:
	return float(_config().get("rain", 0.0))


## How much of the car's grip survives the road. 1.0 is dry.
func grip_factor() -> float:
	if GRIP.has(_weather):
		return float(GRIP[_weather])
	return 1.0


func rain_node() -> CPUParticles3D:
	return _rain


func set_player(player: Node3D) -> void:
	_player = player


func _config() -> Dictionary:
	return configuration_for(_weather)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = _rng.randf_range(MIN_DURATION, MAX_DURATION)
		set_weather(_pick_next())
	# Lightning: a bright frame, then a rumble.
	if _flash_left > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		if _flash_left <= 0.0 and _clock != null:
			_clock.set_weather_flash(0.0)
	if _weather == "storm":
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = _rng.randf_range(LIGHTNING_PERIOD * 0.6, LIGHTNING_PERIOD * 1.6)
			_flash_left = FLASH_TIME
			if _clock != null:
				_clock.set_weather_flash(FLASH_STRENGTH)
			AudioManager.play_thunder()
	_follow_player()


func _pick_next() -> String:
	var table: Array = CHAPTER_TABLE.get(_chapter, ["clear"])
	var options: Array = []
	for entry in table:
		if str(entry) != _weather:
			options.append(str(entry))
	if options.is_empty():
		return _weather
	return str(options[_rng.randi_range(0, options.size() - 1)])


func _apply() -> void:
	var config := _config()
	if _env != null:
		_env.fog_enabled = true
		_env.fog_density = lerpf(_env.fog_density, float(config.get("fog", 0.004)), 0.65)
		_env.fog_light_color = config.get("fog_color", Color(0.93, 0.88, 0.76))
	if _clock != null:
		_clock.set_weather_scale(float(config.get("scale", 1.0)))
	_wet_ground()
	_ensure_rain()
	if _rain != null:
		_rain.emitting = is_raining()
		_rain.amount = maxi(int(RAIN_AMOUNT * rain_amount()), 1)


## The ground plane is the only surface big enough to read as "wet".
func _wet_ground() -> void:
	if not is_inside_tree():
		return
	var wet := is_raining()
	for node in get_tree().get_nodes_in_group("ground_plane"):
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		var material := mesh.material_override as StandardMaterial3D
		if material == null:
			continue
		material.roughness = WET_ROUGHNESS if wet else DRY_ROUGHNESS
		material.metallic = WET_METALLIC if wet else 0.0
		material.albedo_color = WET_TINT if wet else Color(1, 1, 1, 1)


func _ensure_rain() -> void:
	if _rain != null and is_instance_valid(_rain):
		return
	var rain := CPUParticles3D.new()
	rain.name = "Rain"
	rain.amount = RAIN_AMOUNT
	rain.lifetime = 1.1
	rain.preprocess = 1.0
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(RAIN_AREA, 0.5, RAIN_AREA)
	rain.direction = Vector3(0.12, -1.0, 0.06)
	rain.spread = 4.0
	rain.initial_velocity_min = 16.0
	rain.initial_velocity_max = 22.0
	rain.gravity = Vector3(0.0, -9.0, 0.0)
	rain.scale_amount_min = 0.4
	rain.scale_amount_max = 0.9
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.7, 0.035)
	rain.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.78, 0.86, 0.55)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain.material_override = material
	rain.emitting = is_raining()
	add_child(rain)
	_rain = rain


func _follow_player() -> void:
	if _rain == null or not is_instance_valid(_rain):
		return
	if _player == null or not is_instance_valid(_player):
		if not is_inside_tree():
			return
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	_rain.global_position = _player.global_position + Vector3(0.0, RAIN_HEIGHT, 0.0)
