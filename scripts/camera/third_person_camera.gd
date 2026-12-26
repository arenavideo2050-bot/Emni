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
	# Wider lens on upright phones so the street is not cropped.
	($SpringArm3D/Camera3D as Camera3D).fov = 84.0 if UIManager.is_portrait() else 70.0
	# Phase 5 polish: ease the camera closer during dialogues; Phase 8
	# pulls it back behind the car so the whole vehicle stays in frame.
	var target_length := 9.0 if photo_mode else 5.2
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


func _apply_rotation() -> void:
	rotation.y = yaw
	if is_instance_valid(spring_arm):
		spring_arm.rotation.x = pitch
