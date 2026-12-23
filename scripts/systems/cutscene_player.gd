extends Node3D
## CutscenePlayer — cinematic camera playback for scripted moments
## (Phase 3). Cutscenes are data in data/cutscenes/*.json: a list of
## camera shots {camera_position, look_at, duration, subtitle_key}.
## During playback the player camera is disabled, input is locked and
## subtitles show in the HUD. On finish the player camera is restored
## and `finished` is emitted so MissionSystem can advance.

signal finished(cutscene_id: String)

const CUTSCENES_DIR := "res://data/cutscenes/"

var is_playing: bool = false

var _camera: Camera3D
var _shots: Array = []
var _shot_index: int = 0
var _shot_timer: float = 0.0
var _from_position: Vector3 = Vector3.ZERO
var _to_position: Vector3 = Vector3.ZERO
var _current_id: String = ""


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.fov = 55.0
	_camera.current = false
	add_child(_camera)


static func validate_cutscene_data(data: Dictionary) -> bool:
	if str(data.get("cutscene_id", "")) == "":
		return false
	var shots: Variant = data.get("shots")
	if not (shots is Array) or shots.is_empty():
		return false
	for shot in shots:
		if not (shot is Dictionary):
			return false
		if not (shot.get("camera_position") is Array):
			return false
		if not (shot.get("look_at") is Array):
			return false
		if float(shot.get("duration", 0.0)) <= 0.0:
			return false
	return true


func play(cutscene_id: String) -> void:
	if is_playing:
		return
	var path := CUTSCENES_DIR + cutscene_id + ".json"
	if not FileAccess.file_exists(path):
		push_warning("CutscenePlayer: cutscene not found: %s" % path)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or not validate_cutscene_data(parsed):
		push_warning("CutscenePlayer: invalid cutscene data: %s" % path)
		return
	_current_id = cutscene_id
	_shots = parsed["shots"]
	_shot_index = 0
	_shot_timer = 0.0
	is_playing = true
	_set_player_camera(false)
	_camera.current = true
	_set_player_locked(true)
	_set_fade(1.0)
	_set_letterbox(true)
	_begin_shot(true)
	# Quick fade-in: handled in _process via _fade_timer.
	_fade_target = 0.0
	_fade_timer = 0.6


var _fade_target: float = 0.0
var _fade_timer: float = 0.0


func _process(delta: float) -> void:
	if _fade_timer > 0.0:
		_fade_timer = maxf(_fade_timer - delta, 0.0)
		var alpha := _fade_timer / 0.6
		if _fade_target == 0.0:
			_set_fade(alpha)
		else:
			_set_fade(1.0 - alpha)
		if _fade_timer <= 0.0:
			_set_fade(_fade_target)
	if not is_playing:
		return
	_shot_timer += delta
	var shot: Dictionary = _shots[_shot_index]
	var duration := float(shot.get("duration", 1.0))
	var t := clampf(_shot_timer / duration, 0.0, 1.0)
	_camera.position = _from_position.lerp(_to_position, _smooth(t))
	var look: Array = shot["look_at"]
	_camera.look_at(Vector3(float(look[0]), float(look[1]), float(look[2])), Vector3.UP)
	if _shot_timer >= duration:
		_shot_index += 1
		if _shot_index >= _shots.size():
			_finish()
		else:
			_begin_shot(false)


func _begin_shot(first: bool) -> void:
	var shot: Dictionary = _shots[_shot_index]
	var pos: Array = shot["camera_position"]
	_to_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	_from_position = _camera.position if not first else _to_position + Vector3(0.0, 1.0, 2.0)
	_shot_timer = 0.0
	_show_subtitle(tr(str(shot.get("subtitle_key", ""))))


func _finish() -> void:
	is_playing = false
	_camera.current = false
	_set_player_camera(true)
	_set_player_locked(false)
	_show_subtitle("")
	_set_letterbox(false)
	_fade_target = 0.0
	finished.emit(_current_id)


## Stop without emitting `finished` (quit to menu mid-cutscene).
func abort() -> void:
	is_playing = false
	_camera.current = false
	_fade_timer = 0.0


## A tap, click or key skips to the end (the mission still advances).
func skip() -> void:
	if is_playing:
		_fade_timer = 0.0
		_set_fade(0.0)
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing or _fade_timer > 0.0 or event.is_echo() or not event.is_pressed():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		skip()
		get_viewport().set_input_as_handled()


func _smooth(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


func _set_player_camera(enabled: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var cam := player.get_node_or_null("CameraRig/SpringArm3D/Camera3D")
		if cam != null:
			cam.current = enabled


func _set_player_locked(locked: bool) -> void:
	get_tree().call_group("player", "set_input_locked", locked)


func _show_subtitle(text: String) -> void:
	get_tree().call_group("hud", "show_subtitle", text)


func _set_fade(alpha: float) -> void:
	get_tree().call_group("hud", "set_fade", alpha)


func _set_letterbox(enabled: bool) -> void:
	get_tree().call_group("hud", "set_letterbox", enabled)
