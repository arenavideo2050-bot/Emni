class_name ThirdPersonCamera
extends Node3D
## ThirdPersonCamera — orbit camera rig (yaw on this node, pitch on the
## SpringArm3D child).
##
## PC: mouse motion while the pointer is captured.
## Android: drag deltas accumulated by InputManager (TouchControls).
## Negative pitch raises the camera above the player and looks down.

@export var mouse_sensitivity: float = 0.0025
@export var touch_sensitivity: float = 0.006

@onready var spring_arm: SpringArm3D = $SpringArm3D

var yaw: float = 0.0
var pitch: float = -0.22  # slight high-angle view at spawn
## Set by PlayerController while driving: the camera eases behind the
## car / rickshaw so steering lines up with what the player sees.
var drive_target: Node3D = null
## Phase 21: photo mode. No drive easing, a longer arm and a wider pitch
## range, so the player can frame the street instead of steering it.
var photo_mode: bool = false
## Phase 22: aim-down-sights and a shake channel for impacts, drifts and
## gunshots. Both are additive on top of whatever the camera was doing.
const ADS_FOV := 50.0
const HIP_FOV := 70.0
const ADS_LENGTH := 3.2
const SHAKE_DECAY := 4.0
var _shake: float = 0.0
var _ads_blend: float = 0.0
const DRIVE_PITCH := -0.12
var _drive_blend: float = 0.0


func _ready() -> void:
	add_to_group("camera")
	_apply_rotation()


func _unhandled_input(event: InputEvent) -> void:
	if InputManager.touch_mode or DialogueSystem.is_active:
		return
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	# Click to grab the mouse (required in browsers).
	if not captured and event is InputEventMouseButton and event.pressed \
			and not UIManager.needs_cursor():
		UIManager.capture_mouse()
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		# Without capture, dragging still turns the camera.
		if not captured and motion.button_mask == 0:
			return
		yaw -= motion.relative.x * mouse_sensitivity
		pitch = clampf(pitch - motion.relative.y * mouse_sensitivity, -1.2, 0.6)
		_apply_rotation()


func set_photo_mode(active: bool) -> void:
	photo_mode = active
	if photo_mode and is_instance_valid(spring_arm):
		spring_arm.spring_length = maxf(spring_arm.spring_length, 7.0)


## Kick the camera. 0.3 is a punch landing, 1.0 is a car crash.
func add_shake(amount: float) -> void:
	_shake = clampf(_shake + amount, 0.0, 1.4)


func is_aiming() -> bool:
	return _ads_blend > 0.45


func _process(delta: float) -> void:
	var driving := drive_target != null and is_instance_valid(drive_target) and not photo_mode
	if driving:
		yaw = lerp_angle(yaw, drive_target.rotation.y + PI, 3.0 * delta)
	_apply_rotation()
	# Flatten the look while driving so the car's body and wheels frame
	# the road instead of the roof filling the screen.
	_drive_blend = move_toward(_drive_blend, 1.0 if driving else 0.0, delta * 2.5)
	if _drive_blend > 0.001 and is_instance_valid(spring_arm):
		spring_arm.rotation.x = lerpf(pitch, DRIVE_PITCH, _drive_blend)
	# Aim down sights: tighter lens, camera pulled in over the shoulder.
	var wants_ads := _player_aiming() and not driving and not photo_mode
	_ads_blend = move_toward(_ads_blend, 1.0 if wants_ads else 0.0, delta * 6.0)
	var base_fov := (84.0 if UIManager.is_portrait() else HIP_FOV) - _ads_blend * 20.0
	# A little speed blur substitute: the lens opens up as the car gets fast.
	var speed_fov := 0.0
	if driving and is_instance_valid(drive_target):
		speed_fov = clampf(float(drive_target.get("speed")) / 18.0, 0.0, 1.0) * 8.0
	var camera := $SpringArm3D/Camera3D as Camera3D
	camera.fov = lerpf(camera.fov, base_fov + speed_fov, clampf(delta * 6.0, 0.0, 1.0))
	# Shake rides on the arm, not the body, so aiming stays honest.
	if _shake > 0.001:
		_shake = maxf(_shake - delta * SHAKE_DECAY, 0.0)
		if is_instance_valid(spring_arm):
			spring_arm.position = Vector3(
				randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * _shake * 0.16
	elif is_instance_valid(spring_arm) and spring_arm.position != Vector3.ZERO:
		spring_arm.position = spring_arm.position.lerp(Vector3.ZERO, clampf(delta * 8.0, 0.0, 1.0))
	# Phase 5 polish: ease the camera closer during dialogues; Phase 8
	# pulls it back behind the car so the whole vehicle stays in frame.
	var target_length := 9.0 if photo_mode else lerpf(5.2, ADS_LENGTH, _ads_blend)
	if DialogueSystem.is_active and not photo_mode:
		target_length = 4.2
	elif driving:
		target_length = 6.2
	if is_instance_valid(spring_arm):
		spring_arm.spring_length = lerpf(spring_arm.spring_length, target_length, delta * 3.0)
	if not InputManager.touch_mode:
		return
	var drag := InputManager.consume_look()
	if drag != Vector2.ZERO:
		yaw -= drag.x * touch_sensitivity
		pitch = clampf(pitch - drag.y * touch_sensitivity, -1.2, 0.6)
		_apply_rotation()


## The player's combat node knows whether the sights are up.
func _player_aiming() -> bool:
	if not is_inside_tree():
		return false
	for node in get_tree().get_nodes_in_group("player_combat"):
		if node.has_method("is_aiming"):
			return bool(node.call("is_aiming"))
	return false


func _apply_rotation() -> void:
	rotation.y = yaw
	if is_instance_valid(spring_arm):
		spring_arm.rotation.x = pitch
