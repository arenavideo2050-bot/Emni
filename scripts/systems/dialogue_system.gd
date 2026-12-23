extends Node
## DialogueSystem — data-driven dialogue engine (Phase 2).
##
## Dialogue data lives in data/dialogues/*.json:
##   { dialogue_id, start, effect, lines: { id: {speaker, text_key, next?, choices?} } }
## The DialogueUI scene registers itself via register_ui(); this
## autoload drives it. While a dialogue runs, player input is locked
## (via the "player" group) instead of pausing the whole tree.

signal dialogue_started(dialogue_id: String)
signal dialogue_finished(dialogue_id: String, effect: String)
signal line_changed(speaker: String, text: String)
signal choices_shown(choices: Array)

var is_active: bool = false
var finished_at_msec: int = -1000  ## guards against instant re-trigger

var _current: Dictionary = {}
var _current_line_id: String = ""
var _is_end_line: bool = false
var _awaiting_choice: bool = false
var _current_npc: NPC = null
var _ui: CanvasLayer = null
var _voice_slug: String = ""  # e.g. "abdul" — for assets/audio/dialogue/


func register_ui(ui: CanvasLayer) -> void:
	_ui = ui
	if _ui != null:
		_ui.visible = false


static func validate_dialogue_data(data: Dictionary) -> bool:
	if str(data.get("dialogue_id", "")) == "":
		return false
	var lines: Variant = data.get("lines")
	if not (lines is Dictionary) or lines.is_empty():
		return false
	if not lines.has(str(data.get("start", ""))):
		return false
	for line_id in lines.keys():
		var line: Variant = lines[line_id]
		if not (line is Dictionary):
			return false
		if str(line.get("text_key", "")) == "":
			return false
	return true


func start_dialogue(dialogue_id: String, npc: NPC = null) -> void:
	if is_active:
		return
	var path := "res://data/dialogues/%s.json" % dialogue_id
	if not FileAccess.file_exists(path):
		push_warning("DialogueSystem: dialogue not found: %s" % path)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY or not validate_dialogue_data(parsed):
		push_warning("DialogueSystem: invalid dialogue data: %s" % path)
		return
	_current = parsed
	_current_npc = npc
	# Voice files are named assets/audio/dialogue/<slug>_<line_id>.wav
	# where slug is dialogue_id minus "dialogue_" and "_intro".
	var raw_id := str(parsed.get("dialogue_id", ""))
	_voice_slug = raw_id.trim_prefix("dialogue_").trim_suffix("_intro")
	is_active = true
	UIManager.set_cursor_needed("dialogue", true)
	if npc != null:
		npc.set_talking(true)
	_set_player_locked(true)
	if _ui != null:
		_ui.visible = true
	dialogue_started.emit(dialogue_id)
	_show_line(str(_current.get("start", "")))


func advance() -> void:
	if not is_active or _awaiting_choice:
		return
	if _is_end_line:
		_finish()
		return
	var line: Dictionary = _current["lines"].get(_current_line_id, {})
	var next_id := str(line.get("next", ""))
	if next_id != "":
		_show_line(next_id)


func choose(choice_index: int) -> void:
	if not is_active or not _awaiting_choice:
		return
	var line: Dictionary = _current["lines"].get(_current_line_id, {})
	var choices: Array = line.get("choices", [])
	if choice_index < 0 or choice_index >= choices.size():
		return
	_show_line(str(choices[choice_index].get("next", "")))


func _show_line(line_id: String) -> void:
	var line: Dictionary = _current["lines"].get(line_id, {})
	if line.is_empty():
		_finish()
		return
	_current_line_id = line_id
	_awaiting_choice = line.has("choices")
	_is_end_line = bool(line.get("end", false)) and not line.has("next") and not _awaiting_choice
	line_changed.emit(str(line.get("speaker", "Narrator")), tr(str(line.get("text_key", ""))))
	_play_line_voice(line_id)
	if _awaiting_choice:
		choices_shown.emit(line.get("choices", []))


## Bengali voice acting: recorded lines play when the locale is bn.
## English players see subtitles only (recordings are Bengali).
func _play_line_voice(line_id: String) -> void:
	if _voice_slug == "" or not TranslationServer.get_locale().begins_with("bn"):
		return
	AudioManager.play_voice("res://assets/audio/dialogue/%s_%s.wav" % [_voice_slug, line_id])


func _finish() -> void:
	var dialogue_id := str(_current.get("dialogue_id", ""))
	var effect := str(_current.get("effect", ""))
	is_active = false
	finished_at_msec = Time.get_ticks_msec()
	UIManager.set_cursor_needed("dialogue", false)
	if _current_npc != null:
		_current_npc.set_talking(false)
		_current_npc = null
	_current = {}
	_set_player_locked(false)
	if _ui != null:
		_ui.visible = false
	dialogue_finished.emit(dialogue_id, effect)
	if effect != "":
		MissionSystem.notify_dialogue_effect(effect)


## Drop a running dialogue without applying its effect (quit to menu).
func abort() -> void:
	is_active = false
	_awaiting_choice = false
	_current_npc = null
	_current = {}


func _unhandled_input(event: InputEvent) -> void:
	if not is_active:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("dialogue_next"):
		advance()
		get_viewport().set_input_as_handled()


func _set_player_locked(locked: bool) -> void:
	get_tree().call_group("player", "set_input_locked", locked)
