extends SceneTree
## Headless unit tests for the pure (non-node) logic.
## Run from the project root with Godot installed:
##   godot --headless --path . -s tests/run_tests.gd
## Exits 0 on success, 1 on failure. Tests only static helpers and
## data files — no autoload instances are required.

var _failures: int = 0
var _checks: int = 0


func _init() -> void:
	_test_save_defaults()
	_test_save_merge()
	_test_input_clamp()
	_test_chapter_json()
	_test_mission_json()
	_test_localization_files()

	if _failures == 0:
		print("ALL TESTS PASSED (%d checks)" % _checks)
		quit(0)
	else:
		push_error("TESTS FAILED: %d of %d checks failed" % [_failures, _checks])
		quit(1)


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
	var path := "res://data/chapters/chapter_1952.json"
	_check(FileAccess.file_exists(path), "chapter_1952.json exists")
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(typeof(parsed) == TYPE_DICTIONARY, "chapter_1952.json parses as dictionary")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	_check(str(parsed.get("chapter_id")) == "chapter_1952", "chapter id matches filename")
	_check(int(parsed.get("year", 0)) == 1952, "chapter year is 1952")
	_check((parsed.get("missions") as Array).size() == 5, "chapter has 5 missions")


func _test_mission_json() -> void:
	for i in range(1, 6):
		var path := "res://data/missions/mission_%02d.json" % i
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			_check(typeof(parsed) == TYPE_DICTIONARY and parsed.has("mission_id"), "%s parses with mission_id" % path)


func _test_localization_files() -> void:
	for lang in ["bn", "en"]:
		var path := "res://localization/%s.csv" % lang
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var text := FileAccess.get_file_as_string(path)
			for key in ["menu_new_game", "game_title", "mission_01_title", "mission_05_obj",
					"dlg_abdul_1", "dlg_abdul_choice_1", "dlg_begum_4", "doc_notice_1952_title",
					"doc_21_february_1952_body", "memorial_1952_title", "archive_title",
					"dialogue_ui_next", "hud_prompt_talk", "mission_complete"]:
				_check(text.contains(key), "%s contains %s key" % [path, key])
