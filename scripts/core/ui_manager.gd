extends Node
## UIManager — pause state + mouse capture, shared by gameplay scenes.
##
## The game scene registers its pause overlay via register_pause_overlay().
## Pressing pause (Esc / P on PC, pause button on Android) toggles it.
## Autoloads process while paused, so this works even with the tree paused.

signal paused_changed(is_paused: bool)

var is_paused: bool = false
var _pause_overlay: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func register_pause_overlay(overlay: Control) -> void:
	_pause_overlay = overlay
	if _pause_overlay != null:
		_pause_overlay.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _pause_overlay == null:
		return  # No gameplay scene active (e.g. main menu).
	if event.is_action_pressed("pause"):
		toggle_pause()


func toggle_pause() -> void:
	if get_tree().paused:
		resume()
	else:
		pause()


func pause() -> void:
	if is_paused:
		return
	get_tree().paused = true
	is_paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _pause_overlay != null:
		_pause_overlay.visible = true
	paused_changed.emit(true)


func resume() -> void:
	if not is_paused:
		return
	get_tree().paused = false
	is_paused = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if not InputManager.touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	paused_changed.emit(false)


func capture_mouse() -> void:
	if not InputManager.touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
