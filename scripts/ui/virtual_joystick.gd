extends Control
## VirtualJoystick — bottom-left touch joystick.
## Writes a normalized vector into InputManager.move_vector
## (y = -1 when pushed up = forward). Mouse input also works so the
## controls can be tested in the editor.

const MAX_RADIUS: float = 60.0

var _active_touch: int = -1
var _active_mouse: bool = false
var _knob_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(160, 160)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _active_touch == -1:
			_active_touch = touch.index
			_update_knob(touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _active_touch:
			_active_touch = -1
			_reset()
			accept_event()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _active_touch:
			_update_knob(drag.position)
			accept_event()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_active_mouse = button.pressed
			if button.pressed:
				_update_knob(button.position)
			else:
				_reset()
			accept_event()
	elif event is InputEventMouseMotion and _active_mouse:
		_update_knob((event as InputEventMouseMotion).position)


func _update_knob(local_pos: Vector2) -> void:
	# _gui_input events arrive in control-local coordinates.
	var center := size * 0.5
	_knob_offset = (local_pos - center).limit_length(MAX_RADIUS)
	InputManager.move_vector = InputManager.clamp_move_vector(
		Vector2(_knob_offset.x / MAX_RADIUS, _knob_offset.y / MAX_RADIUS)
	)
	queue_redraw()


func _reset() -> void:
	_knob_offset = Vector2.ZERO
	InputManager.move_vector = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, MAX_RADIUS, Color(1, 1, 1, 0.12))
	draw_arc(center, MAX_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 2.0)
	draw_circle(center + _knob_offset, 26.0, Color(1, 1, 1, 0.35))
