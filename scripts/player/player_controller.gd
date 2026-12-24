extends CharacterBody3D
class_name PlayerController
## PlayerController — third-person character movement.
##
## Reads PC InputMap actions, or InputManager touch state on Android.
## Movement is camera-relative. Interaction scans the "interactable"
## group for the nearest node in range and shows a prompt via signal.

signal interact_prompt_changed(prompt: String)

@export var walk_speed: float = 5.0
@export var sprint_speed: float = 8.5
@export var acceleration: float = 14.0
@export var jump_velocity: float = 5.2
@export var gravity: float = 18.0

@onready var camera_rig: ThirdPersonCamera = $CameraRig
@onready var model: Node3D = $Model
@onready var combat: PlayerCombat = $Combat

var _walk_time: float = 0.0
var _walk_phase: float = 0.0
var _step_timer: float = 0.0
var _current_interactable: Node3D = null
var _driving: Node3D = null
var input_locked: bool = false
var _rig: Dictionary = {}


func _ready() -> void:
	add_to_group("player")
	_build_rig(Color(0.92, 0.9, 0.82))


func set_input_locked(locked: bool) -> void:
	input_locked = locked


# --- Vehicles ----------------------------------------------------------------

func is_driving() -> bool:
	return _driving != null and is_instance_valid(_driving)


func current_vehicle() -> Node3D:
	return _driving if is_driving() else null


## Called by DriveableVehicle. The body stops simulating while it rides
## along; the vehicle moves the player to its seat every physics frame.
func begin_driving(vehicle: Node3D) -> void:
	_driving = vehicle
	_current_interactable = null
	interact_prompt_changed.emit("")
	set_input_locked(true)
	velocity = Vector3.ZERO
	if model != null:
		model.visible = false
		model.position.y = 0.0
	if camera_rig != null:
		camera_rig.drive_target = vehicle
	if combat != null:
		combat.set_aim_source(vehicle)
	set_physics_process(false)
	var shape := get_node_or_null("CollisionShape3D")
	if shape is CollisionShape3D:
		(shape as CollisionShape3D).set_deferred("disabled", true)


func end_driving(exit_position: Vector3) -> void:
	_driving = null
	global_position = exit_position
	if model != null:
		model.visible = true
	if camera_rig != null:
		camera_rig.drive_target = null
	if combat != null:
		combat.set_aim_source(null)
	var shape := get_node_or_null("CollisionShape3D")
	if shape is CollisionShape3D:
		(shape as CollisionShape3D).set_deferred("disabled", false)
	set_physics_process(true)
	set_input_locked(false)


## Apply a character definition (speeds + body colour).
## Called by CharacterSystem via the "player" group.
func apply_character(data: Dictionary) -> void:
	walk_speed = float(data.get("walk_speed", 5.0))
	sprint_speed = float(data.get("sprint_speed", 8.5))
	var color: Array = data.get("color", [0.2, 0.4, 0.7])
	if color.size() == 3:
		_build_rig(Color(float(color[0]), float(color[1]), float(color[2])))


func _build_rig(shirt: Color) -> void:
	_rig = CharacterRig.build(model, {"style": "pajama", "shirt": shirt,
		"lower": Color(0.9, 0.88, 0.8)})
	if combat != null:
		combat.attach_rig(_rig)


## Swing the player's melee attack (also used by the headless bot).
func attack() -> bool:
	return combat.attack() if combat != null else false


func _unhandled_input(event: InputEvent) -> void:
	if input_locked or DialogueSystem.is_active:
		return
	if event.is_action_pressed("switch_character"):
		CharacterSystem.cycle_character()


func _physics_process(delta: float) -> void:
	# Gravity
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = -1.0
	else:
		velocity.y -= gravity * delta

	var input_vec := Vector2.ZERO if input_locked else _get_input_vector()
	var speed := sprint_speed if _is_sprint_held() and not input_locked else walk_speed
	var direction := _camera_relative_direction(input_vec)

	if direction.length() > 0.01:
		velocity.x = move_toward(velocity.x, direction.x * speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * speed, acceleration * delta)
		_face_direction(direction, delta)
		_walk_time += delta * (10.0 if speed > walk_speed else 7.0)
		_walk_phase += delta * (11.0 if speed > walk_speed else 8.0)
		model.position.y = abs(sin(_walk_time)) * 0.04
		CharacterRig.animate(_rig, _walk_phase, 1.0)
		_step_timer -= delta
		if is_on_floor() and _step_timer <= 0.0:
			AudioManager.play_footstep()
			_step_timer = 0.3 if speed > walk_speed else 0.38
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		CharacterRig.animate(_rig, _walk_phase, 0.0)
		CharacterRig.idle_bob(model, Time.get_ticks_msec() * 0.001)

	# Read the requests every frame so touch presses never queue up.
	var wants_jump := _is_jump_requested()
	var wants_interact := _is_interact_requested()
	var can_act := not input_locked and not DialogueSystem.is_active \
		and Time.get_ticks_msec() - DialogueSystem.finished_at_msec > 250

	if wants_jump and can_act and is_on_floor():
		velocity.y = jump_velocity

	move_and_slide()
	_update_interaction()

	if wants_interact and can_act and _current_interactable != null:
		_current_interactable.call("interact", self)


# --- Input abstraction (PC <-> Android) --------------------------------------

func _get_input_vector() -> Vector2:
	if InputManager.touch_mode and InputManager.move_vector.length() > 0.05:
		return InputManager.clamp_move_vector(InputManager.move_vector)
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


func _is_sprint_held() -> bool:
	return Input.is_action_pressed("sprint") or InputManager.sprint_held


func _is_jump_requested() -> bool:
	return Input.is_action_just_pressed("jump") or InputManager.consume_jump()


func _is_interact_requested() -> bool:
	return Input.is_action_just_pressed("interact") or InputManager.consume_interact()


# --- Movement helpers ---------------------------------------------------------

func _camera_relative_direction(input_vec: Vector2) -> Vector3:
	var forward := -camera_rig.global_transform.basis.z
	var right := camera_rig.global_transform.basis.x
	forward.y = 0.0
	right.y = 0.0
	if forward.length() < 0.01 or right.length() < 0.01:
		return Vector3.ZERO
	forward = forward.normalized()
	right = right.normalized()
	# input_vec.y is -1 when pressing forward (Input.get_vector convention).
	var dir := right * input_vec.x + forward * (-input_vec.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	return dir


func _face_direction(direction: Vector3, delta: float) -> void:
	var target_yaw := atan2(direction.x, direction.z)
	model.rotation.y = lerp_angle(model.rotation.y, target_yaw, 12.0 * delta)


# --- Interaction ---------------------------------------------------------------

## Duck-typed so vehicles (a CharacterBody3D) can join the interaction
## group next to the Node3D interactables.
func _update_interaction() -> void:
	if is_driving():
		return
	var nearest: Node3D = null
	var nearest_dist: float = INF
	for node in get_tree().get_nodes_in_group("interactable"):
		var candidate := node as Node3D
		if candidate == null or not candidate.has_method("interact") \
				or not candidate.has_method("get_prompt"):
			continue
		var raw_reach: Variant = candidate.get("interact_distance")
		var reach: float = 2.5
		if raw_reach is float or raw_reach is int:
			reach = float(raw_reach)
		var dist := global_position.distance_to(candidate.global_position)
		if dist <= reach and dist < nearest_dist:
			nearest = candidate
			nearest_dist = dist
	if nearest != _current_interactable:
		_current_interactable = nearest
		if nearest != null:
			interact_prompt_changed.emit(str(nearest.call("get_prompt")))
		else:
			interact_prompt_changed.emit("")
