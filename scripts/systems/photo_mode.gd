class_name PhotoMode
extends Node
## PhotoMode — put the camera down and take a picture (Phase 21).
##
## **F2** anywhere on foot or behind the wheel: the interface disappears, the
## camera arm pulls back and the mouse (or a drag) orbits the world instead of
## steering it. **Left click** writes a PNG to `user://photos/`. **F2** again
## puts everything back the way it was.
##
## Nothing here touches the save file: photos are files on disk, and the count
## is whatever is in the folder. Headless runs (CI) have no viewport texture,
## so `capture()` answers false instead of crashing — the tests care about the
## toggle and the folder, not about pixels.

const PHOTO_DIR := "user://photos"
const MAX_PHOTOS := 500
const PREFIX := "photo_"

var _active: bool = false
var _shots: int = 0


func _ready() -> void:
	add_to_group("photo_mode")
	_ensure_dir()
	_shots = _count_on_disk()


func is_active() -> bool:
	return _active


func photo_dir() -> String:
	return PHOTO_DIR


func photo_count() -> int:
	return _shots


func toggle() -> bool:
	if _active:
		close()
	else:
		open()
	return _active


func open() -> void:
	if _active:
		return
	_active = true
	if is_inside_tree():
		get_tree().call_group("player", "set_input_locked", true)
		get_tree().call_group("hud", "set_photo_hidden", true)
		for node in get_tree().get_nodes_in_group("camera"):
			if node.has_method("set_photo_mode"):
				node.call("set_photo_mode", true)
		UIManager.capture_mouse()
		get_tree().call_group("hud", "show_toast", tr("hud_photo_hint"))


func close() -> void:
	if not _active:
		return
	_active = false
	if is_inside_tree():
		get_tree().call_group("hud", "set_photo_hidden", false)
		for node in get_tree().get_nodes_in_group("camera"):
			if node.has_method("set_photo_mode"):
				node.call("set_photo_mode", false)
		get_tree().call_group("player", "set_input_locked", false)


## Take the picture. Returns true when a file was actually written.
func capture() -> bool:
	if not _active:
		return false
	_ensure_dir()
	var image := _grab_viewport()
	if image == null:
		return false
	var path := "%s/%s%03d.png" % [PHOTO_DIR, PREFIX, _shots + 1]
	if image.save_png(path) != OK:
		return false
	_shots += 1
	if is_inside_tree():
		get_tree().call_group("hud", "show_toast", tr("hud_photo_saved") % _shots)
	return true


func _grab_viewport() -> Image:
	if not is_inside_tree():
		return null
	# CI runs headless: there is no rendered frame to read, and asking for one
	# fills the log with "Parameter "t" is null." instead of a picture.
	if DisplayServer.get_name() == "headless":
		return null
	var viewport := get_viewport()
	if viewport == null:
		return null
	var texture := viewport.get_texture()
	if texture == null:
		return null
	return texture.get_image()


func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(PHOTO_DIR):
		DirAccess.make_dir_recursive_absolute(PHOTO_DIR)


func _count_on_disk() -> int:
	var dir := DirAccess.open(PHOTO_DIR)
	if dir == null:
		return 0
	var total := 0
	for name in dir.get_files():
		if str(name).begins_with(PREFIX) and str(name).ends_with(".png"):
			total += 1
	return mini(total, MAX_PHOTOS)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("photo"):
		toggle()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		return
	if not _active:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			capture()
			# Never let the shutter also count as a punch.
			get_viewport().set_input_as_handled()
