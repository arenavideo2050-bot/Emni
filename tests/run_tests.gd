extends Node
## Headless unit tests for the pure (non-node) logic.
## Runs as a scene so autoload names resolve while scripts compile:
##   godot --headless --path . res://tests/run_tests.tscn
## Exits 0 on success, 1 on failure. Tests only static helpers and
## data files — no autoload instances are required.

var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	_test_save_defaults()
	_test_save_merge()
	_test_input_clamp()
	_test_chapter_json()
	_test_mission_json()
	_test_dialogue_json()
	_test_character_json()
	_test_document_json()
	_test_cutscene_json()
	_test_voice_files()
	_test_localization_files()

	if _failures == 0:
		print("ALL TESTS PASSED (%d checks)" % _checks)
		get_tree().quit(0)
	else:
		push_error("TESTS FAILED: %d of %d checks failed" % [_failures, _checks])
		get_tree().quit(1)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)


func _test_save_defaults() -> void:
	var save_script: GDScript = load("res://scripts/core/save_system.gd")
	var data: Dictionary = save_script.default_save_data()
	_check(int(data.get("version", -1)) == 1, "save version is 1")
	_check(data.has("settings") and data.has("progress") and data.has("stats"), "save has settings/progress/stats")
	_check(str(data["progress"].get("current_chapter")) == "chapter_1952", "default chapter is chapter_1952")
	_check((data["progress"].get("player_position") as Array).size() == 3, "default player position is a Vector3 triplet")


func _test_save_merge() -> void:
	var save_script: GDScript = load("res://scripts/core/save_system.gd")
	var merged: Dictionary = save_script.parse_save_data({"settings": {"locale": "bn"}})
	_check(str(merged["settings"].get("locale")) == "bn", "merge keeps overridden locale")
	_check(float(merged["settings"].get("master_volume_db", 999.0)) == 0.0, "merge fills missing settings from defaults")
	_check(merged.has("progress"), "merge fills missing progress from defaults")
	var corrupt: Dictionary = save_script.parse_save_data({"progress": {"current_chapter": 42}})
	_check(str(corrupt["progress"].get("current_chapter")) == "42", "merge tolerates wrong-typed values without crashing")


func _test_input_clamp() -> void:
	var input_script: GDScript = load("res://scripts/core/input_manager.gd")
	var clamped: Vector2 = input_script.clamp_move_vector(Vector2(2.0, 0.0))
	_check(absf(clamped.length() - 1.0) < 0.001, "move vector clamps to length 1")
	var small: Vector2 = input_script.clamp_move_vector(Vector2(0.3, 0.4))
	_check(small == Vector2(0.3, 0.4), "small move vector passes through unchanged")


func _test_chapter_json() -> void:
	for chapter_id in ["chapter_1952", "chapter_1971"]:
		var path := "res://data/chapters/%s.json" % chapter_id
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		_check(typeof(parsed) == TYPE_DICTIONARY, "%s parses as dictionary" % path)
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		_check(str(parsed.get("chapter_id")) == chapter_id, "chapter id matches filename")
		_check(int(parsed.get("year", 0)) > 0, "chapter has a year")
		_check((parsed.get("missions") as Array).size() >= 4, "chapter has at least 4 missions")
		_check(str(parsed.get("playable_character", "")) != "", "chapter has a playable character")
		for mission_id in parsed.get("missions", []):
			_check(FileAccess.file_exists("res://data/missions/%s.json" % mission_id), "mission %s exists" % mission_id)


func _test_mission_json() -> void:
	var mission_script: GDScript = load("res://scripts/missions/mission_system.gd")
	_check(mission_script != null, "mission_system.gd loads")
	var mission_ids := ["mission_01", "mission_02", "mission_03", "mission_04", "mission_05",
		"mission_1971_01", "mission_1971_02", "mission_1971_03", "mission_1971_04", "mission_1971_05"]
	for mission_id in mission_ids:
		var path := "res://data/missions/%s.json" % mission_id
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			_check(typeof(parsed) == TYPE_DICTIONARY and parsed.has("mission_id"), "%s parses with mission_id" % path)
			if mission_script != null and typeof(parsed) == TYPE_DICTIONARY:
				var errors: Array = mission_script.validate_mission_data(parsed)
				_check(errors.is_empty(), "%s is valid (errors: %s)" % [path, str(errors)])


func _test_dialogue_json() -> void:
	var dialogue_script: GDScript = load("res://scripts/systems/dialogue_system.gd")
	_check(dialogue_script != null, "dialogue_system.gd loads")
	for name in ["dialogue_abdul_intro", "dialogue_rahim_intro", "dialogue_begum_intro", "dialogue_kaloo_intro", "dialogue_fatema_intro", "dialogue_rafiq_intro", "dialogue_ayesha_intro", "dialogue_volunteer_intro"]:
		var path := "res://data/dialogues/%s.json" % name
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			_check(typeof(parsed) == TYPE_DICTIONARY, "%s parses" % path)
			if dialogue_script != null and typeof(parsed) == TYPE_DICTIONARY:
				_check(dialogue_script.validate_dialogue_data(parsed), "%s is valid" % path)
				_check(str(parsed.get("effect", "")) != "", "%s has an effect" % path)


func _test_character_json() -> void:
	var character_script: GDScript = load("res://scripts/player/character_system.gd")
	_check(character_script != null, "character_system.gd loads")
	for name in ["student_01", "rickshaw_01", "fighter_01", "refugee_01"]:
		var path := "res://data/characters/%s.json" % name
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			_check(typeof(parsed) == TYPE_DICTIONARY, "%s parses" % path)
			if character_script != null and typeof(parsed) == TYPE_DICTIONARY:
				_check(character_script.validate_character_data(parsed), "%s is valid" % path)


func _test_document_json() -> void:
	for name in ["document_notice_1952", "document_student_letter_1952", "document_teacher_diary_1952", "document_21_february_1952",
		"document_1971_searchlight", "document_1971_ration", "document_1971_radio", "document_1971_ayesha", "document_1971_victory"]:
		var path := "res://data/documents/%s.json" % name
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			_check(
				typeof(parsed) == TYPE_DICTIONARY
				and str(parsed.get("document_id", "")) == name
				and str(parsed.get("title_key", "")) != ""
				and str(parsed.get("body_key", "")) != "",
				"%s has document_id/title_key/body_key" % path
			)


func _test_cutscene_json() -> void:
	var cutscene_script: GDScript = load("res://scripts/systems/cutscene_player.gd")
	_check(cutscene_script != null, "cutscene_player.gd loads")
	for name in ["cutscene_1952_21_february", "cutscene_1971_victory"]:
		var path := "res://data/cutscenes/%s.json" % name
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			_check(typeof(parsed) == TYPE_DICTIONARY, "%s parses" % path)
			if cutscene_script != null and typeof(parsed) == TYPE_DICTIONARY:
				_check(cutscene_script.validate_cutscene_data(parsed), "%s is valid" % path)
				_check((parsed.get("shots") as Array).size() >= 3, "%s has at least 3 shots" % path)


func _test_voice_files() -> void:
	# Bengali voice acting (Phases 5-6): every NPC line is recorded.
	for name in ["abdul_line_1", "abdul_line_2", "abdul_line_3a", "abdul_line_3b",
			"abdul_line_4", "rafiq_line_1", "rafiq_line_2", "rafiq_line_3", "rafiq_line_4",
			"ayesha_line_1", "ayesha_line_2", "ayesha_line_3", "ayesha_line_4",
			"begum_line_1", "begum_line_2", "begum_line_3", "begum_line_4",
			"kaloo_line_1", "kaloo_line_2", "kaloo_line_3",
			"fatema_line_1", "fatema_line_2", "fatema_line_3"]:
		var path := "res://assets/audio/dialogue/%s.wav" % name
		_check(FileAccess.file_exists(path), "voice file %s exists" % name)


func _test_localization_files() -> void:
	for lang in ["bn", "en"]:
		var path := "res://localization/%s.csv" % lang
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var text := FileAccess.get_file_as_string(path)
			for key in ["menu_new_game", "game_title", "mission_01_title", "mission_05_obj",
					"dlg_abdul_1", "dlg_abdul_choice_1", "dlg_begum_4", "doc_notice_1952_title",
					"doc_21_february_1952_body", "memorial_1952_title", "archive_title",
					"dialogue_ui_next", "hud_prompt_talk", "mission_complete",
					"cut_1952_1", "cut_1952_4", "dlg_kaloo_1", "dlg_fatema_1"]:
				_check(text.contains(key), "%s contains %s key" % [path, key])
