class_name DriveableVehicle
extends CharacterBody3D
## DriveableVehicle — a car / rickshaw / jeep the player can get into.
##
## The body is a CharacterBody3D (simple, predictable physics on the flat
## maps). Walk up and press E to take the wheel; WASD (or the touch
## joystick) drives, E gets out. Vehicles without a driver can also run
## on autopilot along a list of waypoints — that is the street traffic
## TrafficDirector spawns.
##
## The node joins the "interactable" group and implements get_prompt() /
## interact() so PlayerController's interaction scan picks it up.

signal driving_changed(active: bool)
signal wrecked

const GRAVITY := 18.0
const KMH_PER_UNIT := 3.6

@export var vehicle_kind: String = "car"
@export var body_color: Color = Color(0.32, 0.45, 0.62)
@export var max_speed: float = 13.0
@export var reverse_speed: float = 5.0
@export var acceleration: float = 8.0
@export var brake: float = 14.0
@export var steer_rate: float = 1.7
@export var autopilot: bool = false
@export var waypoints: Array = []
@export var max_health: float = 120.0

## Interaction contract (see PlayerController._update_interaction).
var interact_distance: float = 3.0

var driver: Node3D = null
var speed: float = 0.0
var throttle_override: float = 0.0
## Phase 22: handbrake. Space in a vehicle locks the rear and lets the back
## step out; the HUD and the camera both read `drifting`.
const DRIFT_STEER_BOOST := 2.1
## Phase 26: lane discipline, queues, overtaking and zebra crossings.
const LANE_OFFSET := 1.7          ## metres to the left of the route line
const OVERTAKE_OFFSET := 1.7      ## the swing into the other lane
const OVERTAKE_SECONDS := 3.2
const OVERTAKE_COOLDOWN := 4.0
const OVERTAKE_LOOKAHEAD := 9.0
const OVERTAKE_FASTER_BY := 1.0   ## only pass something meaningfully slower
const QUEUE_GAP := 6.5
const QUEUE_SLOW := 2.0           ## a car this much slower is a queue
const CROSSING_RANGE := 7.0
## Phase 25: brake lights, weight transfer and tyre smoke.
const SMOKE_INTERVAL := 0.07
const TILT_MAX := 0.055
const TAIL_OFF_COLOR := Color(0.42, 0.1, 0.09)
const TAIL_ON_COLOR := Color(1.0, 0.25, 0.18)
## Phase 24: traffic waits at a red light and honks at the player.
const SIGNAL_STOP_RANGE := 9.0
const HONK_RANGE := 4.5
const HONK_COOLDOWN := 7.0
const DRIFT_SPEED_FLOOR := 0.55
var drifting: bool = false
var _honk_cooldown: float = 0.0
var _honks: int = 0
## Phase 26 traffic state.
var _lane_side: float = 1.0
var _overtake_timer: float = 0.0
var _overtake_cooldown: float = 0.0
var _yield: String = ""
## Phase 25 feedback state.
var _brake_lights: Array = []
var _brake_on: bool = false
var _prev_speed: float = 0.0
var _smoke_timer: float = 0.0
var _smoke_puffs: int = 0
var _tail_off: StandardMaterial3D
var _tail_on: StandardMaterial3D
var steer_override: float = 0.0
## Phase 9: chasers steer straight at this node instead of waypoints.
var chase_target: Node3D = null
var health: float = 120.0
var is_wrecked: bool = false
## Phase 17: street traffic you take over counts as stolen until it is
## resprayed or sold; upgrades are per-car and survive a repaint.
var stolen: bool = false
var upgrades: Array[String] = []
const UPGRADE_TIERS := 2

const SMOKE_THRESHOLD := 0.45
var _smoke: CPUParticles3D = null
var _wreck_hint_shown: bool = false
var _driveby_hint_shown: bool = false

## Phase 23: more than one kind of machine. Each entry is the whole
## personality of a vehicle: how fast, how heavy, how well it turns.
const KIND_STATS := {
	"car": {"max_speed": 13.0, "acceleration": 8.0, "steer_rate": 1.7, "max_health": 120.0,
		"reverse_speed": 5.0, "brake": 14.0},
	"rickshaw": {"max_speed": 7.0, "acceleration": 5.0, "steer_rate": 2.2, "max_health": 70.0,
		"reverse_speed": 3.0, "brake": 9.0},
	"jeep": {"max_speed": 15.0, "acceleration": 7.5, "steer_rate": 1.4, "max_health": 220.0,
		"reverse_speed": 5.0, "brake": 13.0},
	"bike": {"max_speed": 20.0, "acceleration": 11.0, "steer_rate": 2.6, "max_health": 55.0,
		"reverse_speed": 2.5, "brake": 16.0},
	"cng": {"max_speed": 9.5, "acceleration": 4.5, "steer_rate": 2.0, "max_health": 95.0,
		"reverse_speed": 3.0, "brake": 10.0},
	"truck": {"max_speed": 11.0, "acceleration": 4.0, "steer_rate": 1.05, "max_health": 420.0,
		"reverse_speed": 4.0, "brake": 8.0},
}

var _wheels: Array = []
var _waypoint_index: int = 0
var _model: Node3D = null


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("vehicle")
	health = max_health
	_model = get_node_or_null("Model")
	_build_shape()
	_build_model()


func get_prompt() -> String:
	if is_wrecked:
		return ""
	return tr("hud_prompt_vehicle")


func interact(player: Node3D) -> void:
	if is_wrecked:
		return
	enter(player)


## Drive speed in km/h, for the HUD.
func kmh() -> int:
	return int(absf(speed) * KMH_PER_UNIT)


func _build_shape() -> void:
	var shape_node := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node == null:
		return
	var box := BoxShape3D.new()
	match vehicle_kind:
		"rickshaw":
			box.size = Vector3(1.5, 1.1, 2.6)
		"jeep":
			box.size = Vector3(1.9, 1.4, 3.8)
		"bike":
			box.size = Vector3(0.7, 1.2, 2.2)
		"cng":
			box.size = Vector3(1.5, 1.6, 2.6)
		"truck":
			box.size = Vector3(2.4, 2.2, 6.2)
		_:
			box.size = Vector3(1.9, 1.3, 4.1)
	shape_node.shape = box
	shape_node.position = Vector3(0.0, box.size.y * 0.5 + 0.1, 0.0)


# --- Enter / exit -------------------------------------------------------------

func enter(player: Node3D) -> void:
	if driver != null or player == null:
		return
	driver = player
	if autopilot:
	# A car that was driving itself down the street is nobody's car.
		stolen = true
	player.call("begin_driving", self)
	AudioManager.play_door()
	AudioManager.play_engine()
	var combat := player.get_node_or_null("Combat")
	if combat != null and combat.has_method("is_armed") and bool(combat.call("is_armed")) \
			and not _driveby_hint_shown:
		_driveby_hint_shown = true
		if is_inside_tree():
			get_tree().call_group("hud", "show_toast", tr("hud_driveby_hint"))
	driving_changed.emit(true)


func exit() -> void:
	if driver == null:
		return
	var player := driver
	driver = null
	speed = 0.0
	throttle_override = 0.0
	steer_override = 0.0
	var spot := global_position + global_transform.basis.x * 2.4
	spot.y = global_position.y + 0.7
	player.call("end_driving", spot)
	driving_changed.emit(false)


## Where the driver sits, in world space.
func seat_position() -> Vector3:
	var offset := Vector3(0.0, 0.9, 0.0)
	match vehicle_kind:
		"rickshaw":
			offset = Vector3(0.0, 1.05, 0.55)
		"jeep":
			offset = Vector3(0.0, 0.95, -0.15)
	return to_global(offset)


# --- Damage -------------------------------------------------------------------

## Cars take gunfire now. Below 45% they smoke; at zero they are wrecks
## that nobody can drive (the driver is thrown out unhurt).
func take_damage(amount: float, _from_dir: Vector3 = Vector3.ZERO) -> void:
	# Phase 22: a hit on the car is felt in the camera.
	if is_inside_tree() and driver != null:
		for node in get_tree().get_nodes_in_group("camera"):
			if node.has_method("add_shake"):
				node.call("add_shake", clampf(amount / 60.0, 0.1, 0.6))
				break
	if is_wrecked or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	AudioManager.play_impact(0.6)
	if _model != null:
		var tween := create_tween()
		tween.tween_property(_model, "scale", Vector3.ONE, 0.16).from(Vector3(1.03, 0.97, 1.03))
	if health <= 0.0:
		_wreck()
	elif health < max_health * SMOKE_THRESHOLD:
		_start_smoke(1.0)


func _wreck() -> void:
	if is_wrecked:
		return
	is_wrecked = true
	speed = 0.0
	throttle_override = 0.0
	chase_target = null
	autopilot = false
	var had_player: bool = driver != null
	if driver != null:
		exit()
	remove_from_group("interactable")
	if _model != null:
		for child in _model.get_children():
			var mesh := child as MeshInstance3D
			if mesh != null:
				mesh.material_override = CharacterRig.material(Color(0.12, 0.11, 0.1))
	_start_smoke(2.2)
	AudioManager.play_shot()
	AudioManager.play_impact(1.0)
	if had_player and not _wreck_hint_shown and is_inside_tree():
		_wreck_hint_shown = true
		get_tree().call_group("hud", "show_toast", tr("hud_vehicle_wrecked"))
	wrecked.emit()


func _start_smoke(strength: float) -> void:
	if _smoke != null or not is_inside_tree():
		return
	var smoke := CPUParticles3D.new()
	smoke.amount = int(16.0 * strength)
	smoke.lifetime = 1.7
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.45
	smoke.direction = Vector3(0.0, 1.0, 0.0)
	smoke.spread = 30.0
	smoke.initial_velocity_min = 0.7
	smoke.initial_velocity_max = 1.9
	smoke.gravity = Vector3(0.0, 0.5, 0.0)
	smoke.scale_amount_min = 0.4
	smoke.scale_amount_max = 1.1
	var puff := SphereMesh.new()
	puff.radius = 0.3
	puff.height = 0.6
	var puff_mat := StandardMaterial3D.new()
	puff_mat.albedo_color = Color(0.17, 0.16, 0.15, 0.45)
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = puff_mat
	smoke.mesh = puff
	smoke.position = Vector3(0.0, 1.15, 0.0)
	add_child(smoke)
	_smoke = smoke


## Phase 17: how many tiers of this upgrade the car already carries.
func upgrade_level(kind: String) -> int:
	var count := 0
	for entry in upgrades:
		if str(entry) == kind:
			count += 1
	return count


## Fit one tier of an upgrade. Returns false when the kind is unknown or
## the car is already fully kitted, so the garage can say so.
func apply_upgrade(kind: String) -> bool:
	if not kind in ["tires", "engine", "armor"]:
		return false
	if upgrade_level(kind) >= UPGRADE_TIERS:
		return false
	upgrades.append(kind)
	match kind:
		"tires":
			# Grip: quicker steering and a little more bite off the line.
			steer_rate *= 1.25
			acceleration *= 1.18
		"engine":
			max_speed *= 1.12
			acceleration *= 1.08
		"armor":
			max_health += 40.0
			health = max_health
	return true


## The yard pays for hot metal; a respray makes a car clean again.
func is_stolen() -> bool:
	return stolen


## Spray booth: new paint, full health, no smoke, drivable again even if
## it was a wreck. `color` black means "pick something loud".
func repaint(color: Color = Color(0, 0, 0)) -> void:
	if color.r <= 0.001 and color.g <= 0.001 and color.b <= 0.001:
		body_color = Color(randf_range(0.25, 0.85), randf_range(0.3, 0.8), randf_range(0.35, 0.9))
	else:
		body_color = color
	is_wrecked = false
	stolen = false
	health = max_health
	add_to_group("interactable")
	if _smoke != null:
		_smoke.queue_free()
		_smoke = null
	_build_model()
	AudioManager.play_spray()


# --- Driving ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -1.0

	if is_wrecked:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if driver != null:
		_drive_by_player(delta)
	elif chase_target != null and is_instance_valid(chase_target):
		_drive_chase(delta)
	elif autopilot:
		_drive_autopilot(delta)
	else:
		speed = move_toward(speed, 0.0, brake * delta)

	var forward := global_transform.basis.z
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	move_and_slide()
	_spin_wheels(delta)
	update_feedback(delta)
	if driver != null:
		_carry_driver()


func _drive_by_player(delta: float) -> void:
	if Input.is_action_just_pressed("interact") or InputManager.consume_interact():
		exit()
		return
	if Input.is_action_just_pressed("jump") or InputManager.consume_jump():
		AudioManager.play_horn()
	# Drive-by: the same attack button fires out of the window.
	if Input.is_action_just_pressed("attack") or InputManager.consume_attack():
		if driver.has_method("attack"):
			driver.call("attack")
	var handbrake := _is_handbrake_held()
	var throttle := _read_throttle()
	var steer := _read_steer()
	# A handbrake turn: the wheels lock, the tail steps out, the car keeps
	# most of its speed — the thing every arcade chase is built on.
	var was_drifting := drifting
	drifting = handbrake and absf(speed) > 3.0 * road_grip() and absf(steer) > 0.15
	if drifting and not was_drifting:
		AudioManager.play_skid()
	if drifting:
		speed = move_toward(speed, speed * DRIFT_SPEED_FLOOR, brake * 0.35 * delta)
		rotation.y += steer * steer_rate * DRIFT_STEER_BOOST * delta * signf(speed)
		return
	if throttle > 0.05:
		speed = move_toward(speed, max_speed * throttle, acceleration * delta)
	elif throttle < -0.05:
		speed = move_toward(speed, -reverse_speed, brake * delta)
	else:
		speed = move_toward(speed, 0.0, brake * 0.6 * delta)
	_steer(steer, delta)


func _drive_autopilot(delta: float) -> void:
	_honk_cooldown = maxf(_honk_cooldown - delta, 0.0)
	_overtake_timer = maxf(_overtake_timer - delta, 0.0)
	_overtake_cooldown = maxf(_overtake_cooldown - delta, 0.0)
	if waypoints.is_empty():
		_yield = ""
		speed = move_toward(speed, 0.0, brake * delta)
		return
	var forward := _travel_direction()
	# Dhaka drivers brake for pedestrians (and it keeps traffic from
	# shoving the player around during a mission).
	if _player_close():
		_yield = "player"
		if _player_within(HONK_RANGE):
			_honk()
		speed = move_toward(speed, 0.0, brake * 1.5 * delta)
		return
	# Phase 24: a red light means a red light.
	if _waiting_for_signal():
		_yield = "signal"
		speed = move_toward(speed, 0.0, brake * 1.8 * delta)
		return
	# Phase 26: somebody on the zebra has the right of way.
	if _crossing_blocked():
		_yield = "pedestrian"
		speed = move_toward(speed, 0.0, brake * 1.4 * delta)
		return
	_update_overtake(forward, delta)
	# A queue only forms when we are not already pulling out to pass.
	if _overtake_timer <= 0.0 and _queued_behind(forward):
		_yield = "queue"
		speed = move_toward(speed, 0.0, brake * 1.6 * delta)
		return
	_yield = ""
	var point: Variant = waypoints[_waypoint_index % waypoints.size()]
	if not (point is Array) or (point as Array).size() < 3:
		return
	var raw := point as Array
	var target := Vector3(float(raw[0]), 0.0, float(raw[2]))
	# Keep to the lane: the route line is the middle of the road, not the car.
	target += _lane_left(forward) * lane_offset()
	var to := target - global_position
	to.y = 0.0
	if to.length() < 2.5:
		_waypoint_index = (_waypoint_index + 1) % waypoints.size()
		return
	var desired := atan2(to.x, to.z)
	rotation.y = lerp_angle(rotation.y, desired, 2.0 * delta)
	speed = move_toward(speed, max_speed * 0.55, acceleration * delta)


## Which side of the route line this car sits on, in metres. Positive is the
## car's own lane; negative means it is out passing somebody.
func lane_offset() -> float:
	if not autopilot:
		return 0.0
	return LANE_OFFSET * _lane_side


func is_overtaking() -> bool:
	return _overtake_timer > 0.0


## Why this car is standing still: "", "player", "signal", "pedestrian",
## "queue". The HUD, the tests and (one day) a traffic sergeant read this.
func yield_reason() -> String:
	return _yield


## The direction the car is pointed, flattened onto the ground.
func _travel_direction() -> Vector3:
	var forward := global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		return Vector3(0.0, 0.0, 1.0)
	return forward.normalized()


## Left of a forward vector, on the ground plane.
func _lane_left(forward: Vector3) -> Vector3:
	return Vector3(forward.z, 0.0, -forward.x)


## Start a pass when something meaningfully slower is up the road and the far
## lane has room. Ends on its own after `OVERTAKE_SECONDS`.
func _update_overtake(forward: Vector3, _delta: float) -> void:
	if _overtake_timer > 0.0:
		return
	if _overtake_cooldown > 0.0:
		_lane_side = 1.0
		return
	var ahead := _car_ahead(forward, OVERTAKE_LOOKAHEAD)
	if ahead == null:
		_lane_side = 1.0
		return
	if absf(speed) < absf(ahead.speed) + OVERTAKE_FASTER_BY:
		_lane_side = 1.0
		return
	if _car_ahead(forward, OVERTAKE_LOOKAHEAD, -1.0) != null:
		# Somebody is already out there; wait our turn.
		_lane_side = 1.0
		return
	_overtake_timer = OVERTAKE_SECONDS
	_overtake_cooldown = OVERTAKE_SECONDS + OVERTAKE_COOLDOWN
	_lane_side = -1.0
	AudioManager.play_horn()


## Somebody stopped or crawling in front of us, nose to tail.
func _queued_behind(forward: Vector3) -> bool:
	var ahead := _car_ahead(forward, QUEUE_GAP)
	if ahead == null:
		return false
	if absf(ahead.speed) < 1.0:
		return true
	return absf(speed) - absf(ahead.speed) > QUEUE_SLOW


## The nearest other vehicle up the road in front of us, within `distance`.
## `side` 1.0 looks down our own lane offset, -1.0 down the other one.
func _car_ahead(forward: Vector3, distance: float, side: float = 1.0) -> DriveableVehicle:
	if not is_inside_tree():
		return null
	var best: DriveableVehicle = null
	var best_gap := distance
	for node in get_tree().get_nodes_in_group("vehicle"):
		var other := node as DriveableVehicle
		if other == null or other == self or not is_instance_valid(other):
			continue
		var offset: Vector3 = other.global_position - global_position
		offset.y = 0.0
		var gap := offset.length()
		if gap < 0.8 or gap > best_gap:
			continue
		if forward.dot(offset / gap) < 0.7:
			continue
		# Which lane is it in? Positive is our own, negative the far one.
		var lateral := _lane_left(forward).dot(offset)
		if side > 0.0 and lateral < -0.6:
			continue
		if side < 0.0 and lateral > -0.6:
			continue
		best = other
		best_gap = gap
	return best


## A zebra crossing with somebody on it, in front of us and close enough.
func _crossing_blocked() -> bool:
	if not is_inside_tree():
		return false
	var forward := _travel_direction()
	for node in get_tree().get_nodes_in_group("pedestrian_crossing"):
		var crossing := node as Node3D
		if crossing == null or not is_instance_valid(crossing):
			continue
		var offset: Vector3 = crossing.global_position - global_position
		offset.y = 0.0
		var gap := offset.length()
		if gap > CROSSING_RANGE or gap < 0.01:
			continue
		if forward.dot(offset / gap) < 0.2:
			continue
		if crossing.has_method("is_occupied") and bool(crossing.call("is_occupied")):
			return true
	return false


## Chasers drive straight at the player, slowing when they get close.
func _drive_chase(delta: float) -> void:
	var to := chase_target.global_position - global_position
	to.y = 0.0
	var distance := to.length()
	if distance < 6.5:
		speed = move_toward(speed, 0.0, brake * 1.2 * delta)
		return
	if distance > 1.0:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 3.0 * delta)
	var wanted := max_speed * clampf(distance / 20.0, 0.5, 1.0)
	speed = move_toward(speed, wanted, acceleration * delta)


## Phase 25: brake lights, weight transfer and tyre smoke. Called every
## physics frame, and by the tests with a fixed speed change.
func update_feedback(delta: float) -> void:
	var slowing := absf(speed) < absf(_prev_speed) - 0.01
	_set_brake_lights(drifting or slowing or is_wrecked)
	var step := maxf(delta, 0.001)
	var accel := (speed - _prev_speed) / step
	var target := clampf(-accel * 0.006, -TILT_MAX, TILT_MAX)
	if _model != null:
		_model.rotation.x = lerpf(_model.rotation.x, target, minf(1.0, 6.0 * step))
	if drifting:
		_smoke_timer -= step
		if _smoke_timer <= 0.0:
			_smoke_timer = SMOKE_INTERVAL
			spawn_smoke_puff()
	_prev_speed = speed


## A puff of tyre smoke behind the rear axle, growing and fading away.
func spawn_smoke_puff() -> void:
	if not is_inside_tree():
		return
	var host := get_parent()
	if host == null:
		return
	var puff := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.32
	mesh.height = 0.64
	mesh.radial_segments = 8
	mesh.rings = 4
	puff.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.86, 0.88, 0.4)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material_override = mat
	host.add_child(puff)
	var behind := global_transform.basis.z * -1.5
	puff.global_position = global_position + behind \
		+ Vector3(randf_range(-0.35, 0.35), 0.18, randf_range(-0.35, 0.35))
	_smoke_puffs += 1
	var tween := puff.create_tween()
	tween.tween_property(puff, "scale", Vector3(2.4, 2.4, 2.4), 0.55)
	tween.parallel().tween_property(puff, "position:y", puff.position.y + 0.7, 0.55)
	tween.tween_callback(puff.queue_free)


func _make_tail_materials() -> void:
	_tail_off = CharacterRig.material(TAIL_OFF_COLOR)
	_tail_on = StandardMaterial3D.new()
	_tail_on.albedo_color = TAIL_ON_COLOR
	_tail_on.emission_enabled = true
	_tail_on.emission = TAIL_ON_COLOR
	_tail_on.emission_energy_multiplier = 2.2


func _set_brake_lights(on: bool) -> void:
	if on == _brake_on:
		return
	_brake_on = on
	var mat: Material = _tail_on if on else _tail_off
	for node in _brake_lights:
		var lamp := node as MeshInstance3D
		if lamp != null and is_instance_valid(lamp):
			lamp.material_override = mat


## The streak the chase camera reads: on under braking, off under power.
func brake_lights_on() -> bool:
	return _brake_on


func smoke_puff_count() -> int:
	return _smoke_puffs


## Nose-up under power, nose-down under the brakes.
func model_tilt() -> float:
	return _model.rotation.x if _model != null else 0.0


## True when a red light is close enough to stop for.
func _waiting_for_signal() -> bool:
	if not is_inside_tree():
		return false
	var lamp: Node = get_tree().get_first_node_in_group("traffic_signal")
	if lamp == null:
		return false
	if not lamp.has_method("is_red"):
		return false
	if not bool(lamp.call("is_red")):
		return false
	var post := lamp as Node3D
	if post == null:
		return false
	return global_position.distance_to(post.global_position) < SIGNAL_STOP_RANGE


## True when the player is within `range` of this car on the flat.
func _player_within(reach: float) -> bool:
	if not is_inside_tree():
		return false
	for node in get_tree().get_nodes_in_group("player"):
		var body := node as Node3D
		if body == null:
			continue
		var flat := body.global_position - global_position
		flat.y = 0.0
		if flat.length() < reach:
			return true
	return false


## An impatient honk at the player, on a cooldown so it stays funny.
func _honk() -> void:
	if _honk_cooldown > 0.0:
		return
	_honk_cooldown = HONK_COOLDOWN
	_honks += 1
	AudioManager.play_horn()


func honk_count() -> int:
	return _honks


func _player_close() -> bool:
	for node in get_tree().get_nodes_in_group("player"):
		var body := node as Node3D
		if body == null:
			continue
		var to := body.global_position - global_position
		to.y = 0.0
		if to.length() < 3.4:
			return true
	return false


## Phase 23: rain takes grip off the road, so the same steering input turns
## less and the handbrake bites sooner.
func road_grip() -> float:
	if not is_inside_tree():
		return 1.0
	var weather := get_tree().get_first_node_in_group("weather")
	if weather != null and weather.has_method("grip_factor"):
		return clampf(float(weather.call("grip_factor")), 0.3, 1.0)
	return 1.0


func _steer(steer: float, delta: float) -> void:
	if absf(steer) < 0.05:
		return
	var grip: float = clampf(absf(speed) / maxf(max_speed, 0.1), 0.12, 1.0) * road_grip()
	rotation.y += steer * steer_rate * grip * delta * signf(speed if absf(speed) > 0.1 else 1.0)


func _read_throttle() -> float:
	if absf(throttle_override) > 0.01:
		return throttle_override
	if InputManager.touch_mode and InputManager.move_vector.length() > 0.15:
		return -InputManager.move_vector.y
	return Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")


func _is_handbrake_held() -> bool:
	if InputManager.handbrake_held:
		return true
	return Input.is_action_pressed("handbrake")


func _read_steer() -> float:
	if absf(steer_override) > 0.01:
		return steer_override
	if InputManager.touch_mode and InputManager.move_vector.length() > 0.15:
		return InputManager.move_vector.x
	return Input.get_action_strength("move_right") - Input.get_action_strength("move_left")


func _carry_driver() -> void:
	if driver == null or not is_instance_valid(driver):
		return
	driver.global_position = seat_position()


func _spin_wheels(delta: float) -> void:
	for wheel in _wheels:
		var node := wheel as Node3D
		if node != null:
			node.rotate_x(speed * delta * 2.2)


# --- Models (primitives, like the rest of the project) ------------------------

## Give this body a kind and the numbers that go with it. Cheap enough to
## call before the node enters the tree (which is what the showroom does).
func apply_kind(kind: String) -> void:
	if not KIND_STATS.has(kind):
		kind = "car"
	vehicle_kind = kind
	var stats: Dictionary = KIND_STATS[kind]
	max_speed = float(stats["max_speed"])
	acceleration = float(stats["acceleration"])
	steer_rate = float(stats["steer_rate"])
	max_health = float(stats["max_health"])
	reverse_speed = float(stats["reverse_speed"])
	brake = float(stats["brake"])
	health = max_health


static func stats_for(kind: String) -> Dictionary:
	if KIND_STATS.has(kind):
		return KIND_STATS[kind]
	return KIND_STATS["car"]


func _build_model() -> void:
	if _model == null:
		return
	_make_tail_materials()
	_brake_lights.clear()
	for child in _model.get_children():
		_model.remove_child(child)
		child.queue_free()
	_wheels.clear()
	match vehicle_kind:
		"rickshaw":
			_build_rickshaw()
		"jeep":
			_build_jeep()
		"bike":
			_build_bike()
		"cng":
			_build_cng()
		"truck":
			_build_truck()
		_:
			_build_car()


## A motorbike: two wheels, a thin frame and a rider-shaped seat.
func _build_bike() -> void:
	var paint: Color = body_color
	_box(_model, Vector3(0.28, 0.34, 1.5), Vector3(0, 0.72, 0), paint)
	_box(_model, Vector3(0.34, 0.14, 0.62), Vector3(0, 0.94, -0.28), Color(0.16, 0.16, 0.18))
	_box(_model, Vector3(0.62, 0.08, 0.12), Vector3(0, 1.06, 0.62), Color(0.22, 0.22, 0.24))
	for x in [-0.16, 0.16]:
		_box(_model, Vector3(0.06, 0.5, 0.06), Vector3(x, 0.98, 0.58), Color(0.3, 0.3, 0.32))
	_box(_model, Vector3(0.2, 0.16, 0.1), Vector3(0, 0.94, 0.78), Color(1.0, 0.95, 0.7))
	_brake_lights.append(_box(_model, Vector3(0.22, 0.12, 0.08),
		Vector3(0, 0.86, -0.86), TAIL_OFF_COLOR))
	_wheel(_model, Vector3(0, 0.36, 0.78), 0.36, 0.14)
	_wheel(_model, Vector3(0, 0.36, -0.78), 0.36, 0.14)


## A CNG three-wheeler: green canopy, one front wheel, mesh doors.
func _build_cng() -> void:
	var paint := Color(0.18, 0.45, 0.3) if body_color == Color(0.32, 0.45, 0.62) else body_color
	_box(_model, Vector3(1.3, 0.7, 2.2), Vector3(0, 0.62, 0), paint)
	_box(_model, Vector3(1.34, 0.9, 1.7), Vector3(0, 1.35, -0.2), paint.lightened(0.12))
	_box(_model, Vector3(1.1, 0.5, 0.06), Vector3(0, 1.35, 0.68), Color(0.16, 0.2, 0.22))
	_box(_model, Vector3(1.24, 0.08, 2.1), Vector3(0, 1.88, -0.1), Color(0.12, 0.14, 0.16))
	for x in [-0.67, 0.67]:
		_box(_model, Vector3(0.05, 0.9, 1.6), Vector3(x, 1.35, -0.2), paint.darkened(0.12))
	_box(_model, Vector3(0.3, 0.16, 0.1), Vector3(0, 0.8, 1.12), Color(1.0, 0.95, 0.7))
	for x in [-0.5, 0.5]:
		_brake_lights.append(_box(_model, Vector3(0.18, 0.12, 0.08),
			Vector3(x, 0.72, -1.14), TAIL_OFF_COLOR))
	_wheel(_model, Vector3(0, 0.34, 1.0), 0.34, 0.16)
	for x in [-0.6, 0.6]:
		_wheel(_model, Vector3(x, 0.34, -1.0), 0.34, 0.18)


## A truck: tall cab, long flatbed, six wheels.
func _build_truck() -> void:
	var paint: Color = body_color
	_box(_model, Vector3(2.3, 0.7, 6.0), Vector3(0, 0.75, 0), paint.darkened(0.15))
	_box(_model, Vector3(2.2, 1.5, 1.9), Vector3(0, 1.85, 2.0), paint)
	_box(_model, Vector3(1.9, 0.7, 0.08), Vector3(0, 2.05, 2.94), Color(0.16, 0.2, 0.24))
	_box(_model, Vector3(2.3, 0.7, 3.6), Vector3(0, 1.4, -1.1), paint.lightened(0.1))
	for z in [0.7, -2.1]:
		_box(_model, Vector3(2.36, 0.14, 0.16), Vector3(0, 1.8, z), Color(0.5, 0.42, 0.3))
	for x in [-1.05, 1.05]:
		for z in [2.0, -2.6, -1.2]:
			_wheel(_model, Vector3(x, 0.48, z), 0.48, 0.3)
	_box(_model, Vector3(2.2, 0.18, 0.3), Vector3(0, 0.5, 3.05), Color(0.22, 0.22, 0.24))
	for x in [-0.9, 0.9]:
		_brake_lights.append(_box(_model, Vector3(0.3, 0.2, 0.1),
			Vector3(x, 1.0, -2.95), TAIL_OFF_COLOR))


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = CharacterRig.material(color)
	parent.add_child(node)
	return node


func _wheel(parent: Node3D, pos: Vector3, radius: float, width: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 14
	node.mesh = mesh
	node.position = pos
	node.rotation.z = PI * 0.5
	node.material_override = CharacterRig.material(Color(0.09, 0.09, 0.1))
	parent.add_child(node)
	_wheels.append(node)
	return node


func _build_car() -> void:
	var paint: Color = body_color
	_box(_model, Vector3(1.85, 0.55, 4.1), Vector3(0, 0.68, 0), paint)
	_box(_model, Vector3(1.6, 0.52, 1.9), Vector3(0, 1.18, -0.15), paint.lightened(0.08))
	_box(_model, Vector3(1.62, 0.34, 1.55), Vector3(0, 1.2, -0.15), Color(0.13, 0.17, 0.21))
	# Rear window and tail lights: the car has to read from the chase camera.
	_box(_model, Vector3(1.34, 0.32, 0.06), Vector3(0, 1.2, -1.09), Color(0.12, 0.16, 0.2))
	for x in [-0.66, 0.66]:
		_brake_lights.append(_box(_model, Vector3(0.3, 0.14, 0.08),
			Vector3(x, 0.82, -2.06), TAIL_OFF_COLOR))
	_box(_model, Vector3(1.9, 0.16, 0.28), Vector3(0, 0.5, 2.05), Color(0.22, 0.22, 0.24))
	_box(_model, Vector3(1.9, 0.16, 0.28), Vector3(0, 0.5, -2.05), Color(0.22, 0.22, 0.24))
	for x in [-0.62, 0.62]:
		_box(_model, Vector3(0.26, 0.16, 0.1), Vector3(x, 0.78, 2.04), Color(1.0, 0.95, 0.72))
	for x in [-0.96, 0.96]:
		for z in [-1.35, 1.35]:
			_wheel(_model, Vector3(x, 0.42, z), 0.42, 0.24)


func _build_rickshaw() -> void:
	var paint: Color = body_color
	_box(_model, Vector3(1.15, 0.14, 1.0), Vector3(0, 0.75, -0.25), paint)
	_box(_model, Vector3(1.15, 0.5, 0.12), Vector3(0, 1.05, -0.72), paint.darkened(0.1))
	_box(_model, Vector3(1.3, 0.08, 1.25), Vector3(0, 1.72, -0.25), Color(0.15, 0.16, 0.18))
	for x in [-0.55, 0.55]:
		_box(_model, Vector3(0.06, 0.95, 0.06), Vector3(x, 1.25, 0.32), Color(0.3, 0.24, 0.18))
		_box(_model, Vector3(0.06, 0.95, 0.06), Vector3(x, 1.25, -0.8), Color(0.3, 0.24, 0.18))
	_box(_model, Vector3(0.12, 0.12, 1.5), Vector3(0, 0.9, 0.9), Color(0.3, 0.24, 0.18))
	_box(_model, Vector3(0.55, 0.1, 0.4), Vector3(0, 0.95, 1.45), Color(0.35, 0.28, 0.2))
	_wheel(_model, Vector3(-0.62, 0.36, -0.5), 0.36, 0.18)
	_wheel(_model, Vector3(0.62, 0.36, -0.5), 0.36, 0.18)
	_wheel(_model, Vector3(0.0, 0.36, 1.15), 0.36, 0.18)


func _build_jeep() -> void:
	var paint: Color = body_color
	_box(_model, Vector3(1.8, 0.6, 3.7), Vector3(0, 0.72, 0), paint)
	_box(_model, Vector3(1.7, 0.5, 1.3), Vector3(0, 1.25, -0.7), paint.darkened(0.08))
	_box(_model, Vector3(1.72, 0.4, 0.1), Vector3(0, 1.35, 0.2), Color(0.16, 0.2, 0.18))
	_box(_model, Vector3(1.9, 0.18, 0.3), Vector3(0, 0.55, 1.9), Color(0.2, 0.22, 0.19))
	for x in [-0.6, 0.6]:
		_brake_lights.append(_box(_model, Vector3(0.26, 0.16, 0.08),
			Vector3(x, 0.9, -1.9), TAIL_OFF_COLOR))
	# Spare wheel on the back.
	var spare := _wheel(_model, Vector3(0, 0.95, -1.95), 0.34, 0.2)
	_wheels.erase(spare)
	spare.rotation.z = 0.0
	spare.rotation.x = PI * 0.5
	for x in [-0.95, 0.95]:
		for z in [-1.2, 1.2]:
			_wheel(_model, Vector3(x, 0.44, z), 0.44, 0.26)
