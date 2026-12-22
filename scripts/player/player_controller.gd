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

@onready var camera_rig: Node3D = $CameraRig
@onready var model: Node3D = $Model

var _walk_time: float = 0.0
var _current_interactable: Interactable = null


func _physics_process(delta: float) -> void:
	# Gravity
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = -1.0
	else:
		velocity.y -= gravity * delta

	var input_vec := _get_input_vector()
	var speed := sprint_speed if _is_sprint_held() else walk_speed
	var direction := _camera_relative_direction(input_vec)

	if direction.length() > 0.01:
		velocity.x = move_toward(velocity.x, direction.x * speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * speed, acceleration * delta)
		_face_direction(direction, delta)
		_walk_time += delta * (10.0 if speed > walk_speed else 7.0)
		model.position.y = abs(sin(_walk_time)) * 0.04
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		model.position.y = move_toward(model.position.y, 0.0, delta * 4.0)

	if _is_jump_requested() and is_on_floor():
		velocity.y = jump_velocity

	move_and_slide()
	_update_interaction()

	if _is_interact_requested() and _current_interactable != null:
		_current_interactable.interact(self)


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

func _update_interaction() -> void:
	var nearest: Interactable = null
	var nearest_dist: float = INF
	for node in get_tree().get_nodes_in_group("interactable"):
		var interactable := node as Interactable
		if interactable == null:
			continue
		var dist := global_position.distance_to(interactable.global_position)
		if dist <= interactable.interact_distance and dist < nearest_dist:
			nearest = interactable
			nearest_dist = dist
	if nearest != _current_interactable:
		_current_interactable = nearest
		if nearest != null:
			interact_prompt_changed.emit(nearest.get_prompt())
		else:
			interact_prompt_changed.emit("")
