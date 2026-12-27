extends Node
## InputManager — single source of truth for PC + Android input state.
##
## PC uses InputMap actions defined in project.godot:
##   WASD move, Mouse camera, E interact, Shift sprint, Space jump, Esc/P pause.
##
## Android uses the TouchControls UI (scenes/ui/touch_controls.tscn) which
## writes into the fields below. PlayerController / camera read InputMap
## first, and fall back to these fields when touch_mode is active.
##
## The same PlayerController + camera serve both platforms — only the
## input mapping differs, never the gameplay code.

var move_vector: Vector2 = Vector2.ZERO  ## x = strafe, y = forward (-1..1)
var look_vector: Vector2 = Vector2.ZERO  ## accumulated drag delta (pixels)
var sprint_held: bool = false
var jump_pressed: bool = false
var interact_pressed: bool = false
var attack_pressed: bool = false
var block_held: bool = false
## Phase 24: the newer verbs, on screen and on a pad.
var cover_pressed: bool = false
var phone_pressed: bool = false
var handbrake_held: bool = false
var touch_mode: bool = false


func _ready() -> void:
	touch_mode = DisplayServer.is_touchscreen_available()
	# Phase 7 combat actions. Registered at runtime so the game also
	# works when project.godot was not re-imported by the editor.
	_add_action("attack", [KEY_F], [MOUSE_BUTTON_LEFT])
	_add_action("block", [KEY_Q], [MOUSE_BUTTON_RIGHT])
	# Phase 24: gamepad bindings, added at runtime so a missing joypad or an
	# old project file can never break a keyboard run.
	_add_joy_button("attack", JOY_BUTTON_X)
	_add_joy_button("block", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_button("interact", JOY_BUTTON_A)
	_add_joy_button("jump", JOY_BUTTON_Y)
	_add_joy_button("cover", JOY_BUTTON_B)
	_add_joy_button("phone", JOY_BUTTON_BACK)
	_add_joy_button("handbrake", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button("pause", JOY_BUTTON_START)
	_add_joy_button("sprint", JOY_BUTTON_LEFT_STICK)
	_add_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)


## A gamepad button, only when the action exists and does not already have it.
func _add_joy_button(action: StringName, button: int) -> void:
	if not InputMap.has_action(action):
		return
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == button:
			return
	var joy := InputEventJoypadButton.new()
	joy.button_index = button
	InputMap.action_add_event(action, joy)


## A gamepad axis direction, e.g. left stick up = move forward.
func _add_joy_axis(action: StringName, axis: int, value: float) -> void:
	if not InputMap.has_action(action):
		return
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadMotion \
				and (event as InputEventJoypadMotion).axis == axis \
				and signf((event as InputEventJoypadMotion).axis_value) == signf(value):
			return
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = value
	InputMap.action_add_event(action, motion)


## Add an InputMap action only when it is missing (never overrides the
## bindings a player set in the editor).
func _add_action(action: StringName, keys: Array = [], mouse_buttons: Array = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = key
		InputMap.action_add_event(action, key_event)
	for index in mouse_buttons:
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = index
		InputMap.action_add_event(action, mouse_event)


func enable_touch_mode() -> void:
	if not touch_mode:
		touch_mode = true
		print("InputManager: touch controls enabled.")


## Drain the accumulated camera-drag delta (called once per frame).
## One-shot touch/pad presses, drained by whoever owns the verb.
func consume_cover() -> bool:
	var pressed := cover_pressed
	cover_pressed = false
	return pressed


func consume_phone() -> bool:
	var pressed := phone_pressed
	phone_pressed = false
	return pressed


func consume_look() -> Vector2:
	var v := look_vector
	look_vector = Vector2.ZERO
	return v


func consume_jump() -> bool:
	var p := jump_pressed
	jump_pressed = false
	return p


func consume_interact() -> bool:
	var p := interact_pressed
	interact_pressed = false
	return p


func consume_attack() -> bool:
	var p := attack_pressed
	attack_pressed = false
	return p


static func clamp_move_vector(v: Vector2) -> Vector2:
	if v.length() > 1.0:
		return v.normalized()
	return v
