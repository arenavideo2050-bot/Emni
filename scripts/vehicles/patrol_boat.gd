class_name PatrolBoat
extends RowBoat
## PatrolBoat — the launch that works the river (Phase 21).
##
## On land a hot car draws a jeep; on the water a hot boat draws this. It has
## no driver: `chase_target` is enough, and the hull steers at it, throttles
## up when it is far away and eases off when it is close. Inside `FIRE_RANGE`
## it puts a burst into the player's hull every `FIRE_PERIOD` seconds, which
## is what makes the ferry run a run.
##
## It never leaves the river strip (it inherits `_float_and_clamp()`), so a
## player who beaches the boat and walks away is safe — and stuck on the bank.

const CHASE_SPEED := 5.4
const FIRE_RANGE := 9.0
const FIRE_PERIOD := 1.8
const HULL_DAMAGE := 7.0
## Searchlight swing, purely for looks.
const LAMP_SWING := 0.9

### `chase_target` is inherited from DriveableVehicle — do not redeclare it.
var _fire_timer: float = FIRE_PERIOD
## Not `_time`: RowBoat already owns that name (bobbing clock).
var _clock: float = 0.0
var _lamp: MeshInstance3D = null


func _ready() -> void:
	super()
	max_speed = CHASE_SPEED
	acceleration = 3.2
	brake = 3.6
	steer_rate = 1.4
	max_health = 220.0
	health = max_health
	interact_distance = 2.5
	remove_from_group("boat_1971")
	add_to_group("patrol_boat")


func get_prompt() -> String:
	return ""


## A launch is not for boarding.
func interact(_player: Node3D) -> void:
	pass


func _physics_process(delta: float) -> void:
	_clock += delta
	if chase_target != null and is_instance_valid(chase_target):
		_chase(delta)
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)
	var forward := global_transform.basis.z
	velocity = Vector3(forward.x * speed, 0.0, forward.z * speed)
	move_and_slide()
	_float_and_clamp(delta)
	_fire_tick(delta)
	if _lamp != null:
		_lamp.rotation.y = sin(_clock * 1.7) * LAMP_SWING


## Steer at the target: yaw follows the bearing, throttle follows the gap.
func _chase(delta: float) -> void:
	var to := chase_target.global_position - global_position
	to.y = 0.0
	var distance := to.length()
	if distance > 0.4:
		var wanted_yaw := atan2(to.x, to.z)
		rotation.y = lerp_angle(rotation.y, wanted_yaw, clampf(delta * 2.2, 0.0, 1.0))
	# Close in, but do not ram: ease off inside FIRE_RANGE.
	var throttle := 1.0 if distance > FIRE_RANGE * 1.4 else 0.35
	speed = move_toward(speed, max_speed * throttle, acceleration * delta)


func _fire_tick(delta: float) -> void:
	if is_wrecked or chase_target == null or not is_instance_valid(chase_target):
		return
	if global_position.distance_to(chase_target.global_position) > FIRE_RANGE:
		_fire_timer = FIRE_PERIOD
		return
	_fire_timer -= delta
	if _fire_timer > 0.0:
		return
	_fire_timer = FIRE_PERIOD
	AudioManager.play_shot()
	if chase_target.has_method("take_damage"):
		chase_target.call("take_damage", HULL_DAMAGE)


# --- Model -------------------------------------------------------------------

func _build_model() -> void:
	_part(Vector3(1.8, 0.5, 4.0), Vector3(0.0, 0.25, 0.0), Color(0.26, 0.28, 0.26))
	_part(Vector3(1.4, 0.6, 1.0), Vector3(0.0, 0.7, -1.2), Color(0.3, 0.33, 0.3))
	_part(Vector3(1.6, 0.1, 1.2), Vector3(0.0, 1.05, -1.2), Color(0.22, 0.24, 0.22))
	_part(Vector3(0.5, 0.5, 0.5), Vector3(0.0, 1.1, 1.4), Color(0.18, 0.19, 0.18))
	_cylinder(Vector3(0.0, 0.5, 1.9), 0.05, 1.4, Color(0.2, 0.22, 0.2))
	var lamp := _part(Vector3(0.22, 0.22, 0.22), Vector3(0.0, 2.0, 1.9), Color(1.0, 0.95, 0.7))
	_lamp = lamp
