extends Node
## UIManager — pause state + mouse capture, shared by gameplay scenes.
##
## The game scene registers its pause overlay via register_pause_overlay().
## Pressing pause (Esc / P on PC, pause button on Android) toggles it.
## Autoloads process while paused, so this works even with the tree paused.

signal paused_changed(is_paused: bool)

var is_paused: bool = false
var _pause_overlay: Control = null
var _cursor_requests: Dictionary = {}  ## UI panels that need a free mouse


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(_fit_screen)
	_fit_screen()


func is_portrait() -> bool:
	var size := get_tree().root.size
	return size.y > size.x


## Phones are often held upright (or have auto-rotate off), so swap
## the design resolution instead of shrinking a landscape layout.
func _fit_screen() -> void:
	get_tree().root.content_scale_size = Vector2i(648, 1152) if is_portrait() else Vector2i(1152, 648)


func register_pause_overlay(overlay: Control) -> void:
	_pause_overlay = overlay
	if _pause_overlay != null:
		_pause_overlay.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_pause_overlay):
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
	if not InputManager.touch_mode and _cursor_requests.is_empty():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	paused_changed.emit(false)


func capture_mouse() -> void:
	if not InputManager.touch_mode:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Clickable UI (dialogue, archive, info panel) calls this so PC
## players can use the mouse, which gameplay keeps captured.
func set_cursor_needed(requester: String, needed: bool) -> void:
	if needed:
		_cursor_requests[requester] = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _cursor_requests.erase(requester) and _cursor_requests.is_empty() and not is_paused:
		capture_mouse()


func needs_cursor() -> bool:
	return not _cursor_requests.is_empty()


func clear_cursor_requests() -> void:
	_cursor_requests.clear()
