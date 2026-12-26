class_name TimeOfDay
extends Node
## TimeOfDay — a slow day/night clock (Phase 16).
##
## The sun climbs through the morning, burns white at noon, sinks warm in
## the evening and leaves a blue night; ambient light follows it. Each
## chapter starts at its own hour, so 1971 opens at dusk and 1952 at
## mid-morning. Nothing in the game rules depends on the clock — it is
## mood, and it makes the searchlight helicopter at night mean something.

const SECONDS_PER_HOUR := 90.0
const NIGHT_ENERGY := 0.10
const DAY_ENERGY := 1.15
const NIGHT_AMBIENT_FACTOR := 0.45
const DAY_AMBIENT_FACTOR := 1.05
## Phase 17: an air-raid blackout scales the whole sky down; the clock
## keeps ticking underneath so the dimming never desyncs it.
const BLACKOUT_SCALE := 0.12

var hour: float = 9.0
var dimmed: bool = false
## Phase 22: weather multiplies the clock's light instead of writing it, so
## the sun still belongs to one system.
var weather_scale: float = 1.0
var weather_flash: float = 0.0

var _sun: DirectionalLight3D
var _env: Environment
var _base_ambient: float = 0.55


func _ready() -> void:
	add_to_group("time_of_day")


## Phase 17: the blackout drill dims the sky through the clock, so only
## one system ever writes to the sun.
func set_dimmed(value: bool) -> void:
	dimmed = value
	_apply()


## Called by WeatherSystem. 1.0 is a clear sky.
func set_weather_scale(value: float) -> void:
	weather_scale = clampf(value, 0.05, 2.0)
	_apply()


## A short brightening for lightning.
func set_weather_flash(value: float) -> void:
	weather_flash = maxf(value, 0.0)
	_apply()


## 0 in daylight, 1 in full dark — the helicopter reads this.
func night_factor() -> float:
	return 1.0 - float(sun_state(hour)["day"])


func configure(sun: DirectionalLight3D, env: Environment) -> void:
	_sun = sun
	_env = env
	if _env != null:
		_base_ambient = _env.ambient_light_energy
	_apply()


func set_chapter(chapter_id: String) -> void:
	match chapter_id:
		"chapter_1971":
			hour = 17.6
		"chapter_1969":
			hour = 16.0
		"chapter_1970":
			hour = 11.0
		"chapter_2024":
			hour = 10.0
		_:
			hour = 9.0
	_apply()


func _process(delta: float) -> void:
	hour = fmod(hour + delta / SECONDS_PER_HOUR, 24.0)
	_apply()


## Sun elevation, energy, colour and ambient factor for an hour of the day.
## Pure, so the tests can call it without a scene.
static func sun_state(hour_of_day: float) -> Dictionary:
	var phase := (hour_of_day - 6.0) / 12.0
	var elevation := sin(phase * PI)
	var day := clampf(elevation * 1.5, 0.0, 1.0)
	var warm := clampf(1.0 - absf(elevation) * 2.2, 0.0, 1.0)
	var color := Color(1.0, 0.93, 0.82).lerp(Color(1.0, 0.72, 0.48), warm)
	var energy := lerpf(NIGHT_ENERGY, DAY_ENERGY, day)
	if day <= 0.001:
		energy = NIGHT_ENERGY
		color = Color(0.55, 0.66, 0.95)
	var ambient := lerpf(NIGHT_AMBIENT_FACTOR, DAY_AMBIENT_FACTOR, day)
	return {
		"elevation": elevation,
		"day": day,
		"energy": energy,
		"ambient_factor": ambient,
		"color": color,
		"pitch": -maxf(elevation, 0.0) * 78.0 - 8.0 * (1.0 - day),
		"yaw": (hour_of_day - 6.0) * 15.0,
	}


func _apply() -> void:
	if _sun == null:
		return
	var state := sun_state(hour)
	var scale := (BLACKOUT_SCALE if dimmed else 1.0) * weather_scale
	_sun.rotation_degrees = Vector3(float(state["pitch"]), float(state["yaw"]), 0.0)
	_sun.light_color = state["color"]
	_sun.light_energy = float(state["energy"]) * scale
	if _env != null:
		_env.ambient_light_energy = _base_ambient * float(state["ambient_factor"]) * scale \
			+ weather_flash * 0.6
