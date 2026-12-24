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
var touch_mode: bool = false


func _ready() -> void:
	touch_mode = DisplayServer.is_touchscreen_available()
	# Phase 7 combat actions. Registered at runtime so the game also
	# works when project.godot was not re-imported by the editor.
	_add_action("attack", [KEY_F], [MOUSE_BUTTON_LEFT])
	_add_action("block", [KEY_Q], [MOUSE_BUTTON_RIGHT])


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
