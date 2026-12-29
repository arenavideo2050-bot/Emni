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
	_test_combat_damage()
	_test_enemy_presets()
	_test_combat_missions()
	_test_weapon_stats()
	_test_vehicle_assets()
	_test_pursuit()
	_test_garage()
	_test_escape_stage()
	_test_car_dealer()
	_test_side_jobs()
	_test_chapter_1969()
	_test_chapter_1970()
	_test_music_tracks()
	_test_checkpost()
	_test_job_board()
	_test_time_of_day()
	_test_chapter_2024()
	_test_blackout_drill()
	_test_patrol_squad()
	_test_chop_shop()
	_test_vehicle_upgrades()
	_test_2024_side_work()
	_test_chapter_1971_night()
	_test_theft_chain()
	_test_city_police()
	_test_boat()
	_test_archive_gallery()
	_test_traffic_signal()
	_test_bus_stop()
	_test_heat_scale()
	_test_checkpost_papers()
	_test_signal_fire()
	_test_ferry_and_patrol_boat()
	_test_owned_vehicles()
	_test_radio_stations()
	_test_audio_volumes()
	_test_photo_mode()
	_test_weather_states()
	_test_search_states()
	_test_drift_and_sights()
	_test_phone_tabs()
	_test_ambient_life()
	_test_cover_system()
	_test_vehicle_kinds()
	_test_wet_roads()
	_test_character_profiles()
	_test_voice_files()
	_test_localization_files()
	_test_interiors()
	_test_interior_doors()
	_test_heist_safe()
	_test_traffic_rules()
	_test_pad_and_touch()
	_test_new_guns()
	_test_car_feedback()
	_test_traffic_lanes()
	_test_crossing()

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
	for chapter_id in ["chapter_1952", "chapter_1969", "chapter_1970", "chapter_1971", "chapter_2024"]:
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
		"mission_1971_00", "mission_1971_01", "mission_1971_02", "mission_1971_02b",
		"mission_1971_03", "mission_1971_04", "mission_1971_05",
		"mission_1971_06", "mission_1971_07", "mission_1971_08", "mission_1971_09",
		"mission_2024_01", "mission_2024_02", "mission_2024_03", "mission_2024_04", "mission_2024_05",
		"mission_2024_06"]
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
		"document_1971_searchlight", "document_1971_ration", "document_1971_radio", "document_1971_ayesha", "document_1971_victory",
		"document_1971_crossing", "document_1971_wireless",
		"document_1971_blackout", "document_1971_river", "document_1971_far_bank",
		"document_1971_signal", "document_1971_ferry",
		"document_2024_archive", "document_2024_fare", "document_2024_memorial"]:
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
	for name in ["cutscene_1952_21_february", "cutscene_1971_intro", "cutscene_1971_victory",
			"cutscene_2024_intro", "cutscene_2024_remember", "cutscene_1971_river",
			"cutscene_1971_signal"]:
		var path := "res://data/cutscenes/%s.json" % name
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			_check(typeof(parsed) == TYPE_DICTIONARY, "%s parses" % path)
			if cutscene_script != null and typeof(parsed) == TYPE_DICTIONARY:
				_check(cutscene_script.validate_cutscene_data(parsed), "%s is valid" % path)
				_check((parsed.get("shots") as Array).size() >= 3, "%s has at least 3 shots" % path)


func _test_combat_damage() -> void:
	var combat_script: GDScript = load("res://scripts/combat/combat_system.gd")
	_check(combat_script != null, "combat_system.gd loads")
	if combat_script == null:
		return
	var bare: Dictionary = combat_script.resolve_damage(100.0, 0.0, 30.0)
	_check(is_equal_approx(float(bare["health"]), 70.0), "30 damage on 100 health leaves 70")
	_check(is_equal_approx(float(bare["armor"]), 0.0), "no armour absorbs nothing")
	# Armour eats 60% of a hit until it is used up.
	var plated: Dictionary = combat_script.resolve_damage(100.0, 50.0, 40.0)
	_check(is_equal_approx(float(plated["armor"]), 26.0), "armour absorbs 24 of a 40 damage hit")
	_check(is_equal_approx(float(plated["health"]), 84.0), "the remaining 16 reaches health")
	var lethal: Dictionary = combat_script.resolve_damage(10.0, 0.0, 99.0)
	_check(is_equal_approx(float(lethal["health"]), 0.0), "health never drops below zero")
	var negative: Dictionary = combat_script.resolve_damage(100.0, 20.0, -5.0)
	_check(is_equal_approx(float(negative["health"]), 100.0), "negative damage is ignored")


func _test_enemy_presets() -> void:
	var enemy_script: GDScript = load("res://scripts/combat/enemy_fighter.gd")
	_check(enemy_script != null, "enemy_fighter.gd loads")
	if enemy_script == null:
		return
	for kind in ["mastan", "razakar", "soldier", "commander"]:
		var preset: Dictionary = enemy_script.get_preset(kind)
		_check(not preset.is_empty(), "enemy preset %s exists" % kind)
		_check(float(preset.get("health", 0.0)) > 0.0, "%s preset has health" % kind)
		_check(float(preset.get("damage", 0.0)) > 0.0, "%s preset has damage" % kind)
		_check(str(preset.get("weapon", "")) in ["fists", "rifle"], "%s preset has a weapon" % kind)
		_check(str(preset.get("name_key", "")) != "", "%s preset has a name key" % kind)
	_check(enemy_script.get_preset("dragon").is_empty(), "unknown enemy type returns no preset")


func _test_combat_missions() -> void:
	var mission_script: GDScript = load("res://scripts/missions/mission_system.gd")
	if mission_script == null:
		_check(false, "mission_system.gd loads for combat stage tests")
		return
	var eliminate := {
		"mission_id": "test", "title_key": "test",
		"stages": [{
			"objective_key": "test_obj", "type": "eliminate", "encounter_id": "test_enc",
			"enemy_type": "mastan", "count": 2, "spawn_points": [[0.0, 0.0, 0.0]],
		}],
	}
	_check(mission_script.validate_mission_data(eliminate).is_empty(), "a complete eliminate stage validates")
	var no_count := eliminate.duplicate(true)
	no_count["stages"][0]["count"] = 0
	_check(not mission_script.validate_mission_data(no_count).is_empty(), "eliminate stage without a count is rejected")
	var bad_enemy := eliminate.duplicate(true)
	bad_enemy["stages"][0]["enemy_type"] = "dragon"
	_check(not mission_script.validate_mission_data(bad_enemy).is_empty(), "unknown enemy type is rejected")
	var no_spawns := eliminate.duplicate(true)
	no_spawns["stages"][0]["spawn_points"] = []
	_check(not mission_script.validate_mission_data(no_spawns).is_empty(), "eliminate stage without spawn points is rejected")
	var survive := eliminate.duplicate(true)
	survive["stages"] = [{
		"objective_key": "test_obj", "type": "survive", "encounter_id": "test_enc",
		"enemy_type": "razakar", "duration": 8.0, "spawn_points": [[0.0, 0.0, 0.0]],
	}]
	_check(mission_script.validate_mission_data(survive).is_empty(), "a complete survive stage validates")
	survive["stages"][0]["duration"] = 0.0
	_check(not mission_script.validate_mission_data(survive).is_empty(), "survive stage without a duration is rejected")
	_check(_mission_has_stage("mission_03", "eliminate"), "1952 mission 03 ends with a fight")
	_check(_mission_has_stage("mission_1971_03", "eliminate"), "1971 mission 03 clears a patrol")
	_check(_mission_has_stage("mission_1971_05", "survive"), "1971 mission 05 holds the gate")


func _mission_has_stage(mission_id: String, stage_type: String) -> bool:
	var path := "res://data/missions/%s.json" % mission_id
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	for stage in parsed.get("stages", []):
		if str(stage.get("type", "")) == stage_type:
			return true
	return false


## Phase 8: firearms are data, so their balance is checked like the
## enemy presets — the HUD and the bot both read these stats.
func _test_weapon_stats() -> void:
	var combat_script: GDScript = load("res://scripts/player/player_combat.gd")
	_check(combat_script != null and combat_script.can_instantiate(), "player_combat.gd loads")
	if combat_script == null or not combat_script.can_instantiate():
		return
	var fists: Dictionary = combat_script.weapon_stats("fists")
	var pistol: Dictionary = combat_script.weapon_stats("pistol")
	var rifle: Dictionary = combat_script.weapon_stats("rifle")
	_check(float(fists.get("range", 99.0)) <= 3.0, "fists stay a melee weapon")
	_check(float(pistol.get("range", 0.0)) >= 20.0, "pistol reaches across the street")
	_check(float(rifle.get("range", 0.0)) > float(pistol.get("range", 0.0)), "rifle outranges the pistol")
	_check(float(rifle.get("damage", 0.0)) > float(pistol.get("damage", 0.0)), "rifle hits harder than the pistol")
	_check(float(pistol.get("cooldown", 0.0)) > 0.0, "pistol has a fire delay")
	var fallback: Dictionary = combat_script.weapon_stats("laser")
	_check(is_equal_approx(float(fallback.get("damage", -1.0)), float(fists.get("damage", 0.0))),
		"unknown weapon falls back to fists")


## Phase 8: vehicles and weapon pickups must stay loadable and wired
## into the game scene, or the streets are empty.
func _test_vehicle_assets() -> void:
	var vehicle_script: GDScript = load("res://scripts/vehicles/vehicle.gd")
	_check(vehicle_script != null, "vehicle.gd loads")
	var traffic_script: GDScript = load("res://scripts/vehicles/traffic_director.gd")
	_check(traffic_script != null, "traffic_director.gd loads")
	var vehicle_scene: PackedScene = load("res://scenes/vehicles/vehicle.tscn")
	_check(vehicle_scene != null, "vehicle.tscn loads")
	var pickup_scene: PackedScene = load("res://scenes/combat/weapon_pickup.tscn")
	_check(pickup_scene != null, "weapon_pickup.tscn loads")
	if vehicle_scene != null:
		var vehicle := vehicle_scene.instantiate()
		_check(vehicle is CharacterBody3D, "a vehicle drives as a CharacterBody3D")
		_check(int(vehicle.collision_layer) == 8, "vehicles live on collision layer 8")
		_check(vehicle.has_method("get_prompt") and vehicle.has_method("interact"),
			"vehicles honour the interaction contract")
		_check(vehicle.has_method("seat_position") and vehicle.has_method("kmh"),
			"vehicles expose seat and speed helpers")
		vehicle.free()
	if pickup_scene != null:
		var pickup := pickup_scene.instantiate()
		_check(pickup.has_method("get_prompt") and pickup.has_method("interact"),
			"weapon pickups honour the interaction contract")
		pickup.free()
	var game_text := FileAccess.get_file_as_string("res://scenes/main/game.tscn")
	_check(game_text.contains("traffic_director.gd"), "game.tscn runs the TrafficDirector")


## Phase 9: the wanted level, chasers and vehicle damage.
func _test_pursuit() -> void:
	var pursuit_script: GDScript = load("res://scripts/combat/pursuit_director.gd")
	_check(pursuit_script != null and pursuit_script.can_instantiate(), "pursuit_director.gd loads")
	if pursuit_script != null and pursuit_script.can_instantiate():
		var director: Node = pursuit_script.new()
		director.raise_heat(9)
		_check(int(director.wanted_level) == 5, "the wanted level caps at five stars")
		director.clear()
		_check(int(director.wanted_level) == 0, "clear() drops the wanted level to zero")
		director.free()
	var pursuit_scene: PackedScene = load("res://scenes/vehicles/pursuit_vehicle.tscn")
	_check(pursuit_scene != null, "pursuit_vehicle.tscn loads")
	if pursuit_scene != null:
		var chaser := pursuit_scene.instantiate()
		_check(float(chaser.max_health) > 0.0, "the patrol car can take damage")
		_check(chaser.has_method("take_damage"), "the patrol car exposes take_damage")
		chaser.free()
	var heli_scene: PackedScene = load("res://scenes/vehicles/patrol_helicopter.tscn")
	_check(heli_scene != null, "patrol_helicopter.tscn loads")
	if heli_scene != null:
		var heli := heli_scene.instantiate()
		_check(heli.has_method("_aim_beam"), "the helicopter can sweep its beam")
		_check(not bool(heli.is_lit), "the beam starts off the player")
		heli.free()
	var vehicle_scene: PackedScene = load("res://scenes/vehicles/vehicle.tscn")
	if vehicle_scene != null:
		var car := vehicle_scene.instantiate()
		_check(not bool(car.is_wrecked), "a fresh car is not a wreck")
		car.take_damage(999.0)
		_check(bool(car.is_wrecked), "a car with no health left is a wreck")
		_check(str(car.get_prompt()) == "", "a wreck cannot be entered")
		car.free()
	var combat_script: GDScript = load("res://scripts/player/player_combat.gd")
	if combat_script != null and combat_script.can_instantiate():
		var has_shot := false
		for entry: Dictionary in combat_script.get_script_signal_list():
			if str(entry.get("name", "")) == "shot_fired":
				has_shot = true
		_check(has_shot, "PlayerCombat reports shots for heat")


## Phase 13: the 1969 chapter is complete data.
func _test_chapter_1969() -> void:
	var data: Dictionary = ChapterManager.load_chapter_data("chapter_1969")
	_check(not data.is_empty(), "chapter_1969 loads")
	_check(int(data.get("year", 0)) == 1969, "the 1969 chapter is dated 1969")
	_check(str(data.get("intro_cutscene", "")) != "", "1969 opens with an intro cutscene")
	_check(str(data.get("next_chapter", "")) == "chapter_1970", "1969 leads into 1970")
	for mission_id in data.get("missions", []):
		var path := "res://data/missions/%s.json" % str(mission_id)
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var mission: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			_check(typeof(mission) == TYPE_DICTIONARY, "%s parses" % path)
	for event_id in data.get("historical_events", []):
		var path := "res://data/historical_events/%s.json" % str(event_id)
		_check(FileAccess.file_exists(path), "%s exists" % path)
	var dialogue: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/dialogues/dialogue_1969_organizer.json"))
	_check(typeof(dialogue) == TYPE_DICTIONARY
		and str((dialogue as Dictionary).get("effect", "")) == "talk_to_1969_organizer",
		"the 1969 organiser dialogue drives the talk stage")


## Phase 16a: the camp job board pays for chores.
func _test_job_board() -> void:
	var script: GDScript = load("res://scripts/systems/job_board.gd")
	if script == null or not script.can_instantiate():
		_check(false, "job_board.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(int(consts.get("PAY", 0)) > 0, "a chore pays taka")
	_check(float(consts.get("TIME_LIMIT", 0.0)) > 0.0, "a chore has a clock")
	var board: Node = script.new()
	if board != null:
		_check(str(board.call("get_prompt")).contains(str(consts.get("PAY", 0))),
			"the job prompt names the pay")
		_check(not bool(board.call("is_job_active")), "no chore runs at spawn")
		board.free()


## Phase 16b: the clock drives the sun.
func _test_time_of_day() -> void:
	var script: GDScript = load("res://scripts/systems/time_of_day.gd")
	if script == null or not script.can_instantiate():
		_check(false, "time_of_day.gd loads")
		return
	var noon: Dictionary = TimeOfDay.sun_state(12.0)
	var midnight: Dictionary = TimeOfDay.sun_state(0.0)
	var dusk: Dictionary = TimeOfDay.sun_state(18.5)
	_check(float(noon["energy"]) > float(midnight["energy"]), "noon is brighter than midnight")
	_check(float(noon["elevation"]) > 0.9, "the sun is overhead at noon")
	_check(float(midnight["elevation"]) < 0.0, "the sun is below the horizon at midnight")
	_check(float(dusk["energy"]) < float(noon["energy"]), "dusk is dimmer than noon")
	var clock: Node = script.new()
	if clock != null:
		clock.call("set_chapter", "chapter_1971")
		_check(float(clock.get("hour")) > 17.0, "1971 opens at dusk")
		clock.call("set_chapter", "chapter_1952")
		_check(float(clock.get("hour")) < 12.0, "1952 opens in the morning")
		clock.free()


## Phase 18a: 1971 ends at the river, after dark.
func _test_chapter_1971_night() -> void:
	var chapter: Dictionary = ChapterManager.load_chapter_data("chapter_1971")
	var missions: Array = chapter.get("missions", [])
	_check(missions.size() == 11, "1971 now runs eleven missions")
	_check(str(missions[missions.size() - 3]) == "mission_1971_07", "the crossing comes before the far bank")
	_check(str(missions[missions.size() - 2]) == "mission_1971_08", "the signal fire follows the crossing")
	_check(str(missions[missions.size() - 1]) == "mission_1971_09", "the ferry run closes the chapter")
	var crossing: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/missions/mission_1971_07.json"))
	_check(typeof(crossing) == TYPE_DICTIONARY
		and str((crossing as Dictionary).get("next_mission", "")) == "mission_1971_08",
		"the crossing chains into the far bank")
	var last_stand: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/missions/mission_1971_05.json"))
	_check(typeof(last_stand) == TYPE_DICTIONARY
		and str((last_stand as Dictionary).get("next_mission", "")) == "mission_1971_06",
		"the last stand chains into the radio mission")
	for name in ["mission_1971_06", "mission_1971_07", "mission_1971_08", "mission_1971_09"]:
		var path := "res://data/missions/%s.json" % name
		_check(FileAccess.file_exists(path), "%s exists" % path)
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			_check(typeof(parsed) == TYPE_DICTIONARY, "%s parses" % name)
			if typeof(parsed) == TYPE_DICTIONARY:
				var script: GDScript = load("res://scripts/missions/mission_system.gd")
				_check(script.validate_mission_data(parsed).is_empty(),
					"%s validates" % name)
				_check(str((parsed as Dictionary).get("reward_document", "")) != "",
					"%s pays an archive record" % name)
	_check(FileAccess.file_exists("res://data/cutscenes/cutscene_1971_river.json"),
		"the river cutscene exists")
	var boat_stage: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/missions/mission_1971_07.json"))
	if typeof(boat_stage) == TYPE_DICTIONARY:
		var stages: Array = (boat_stage as Dictionary).get("stages", [])
		_check(stages.size() == 3, "the boat mission has three stages")
		var last: Dictionary = stages[stages.size() - 1] if not stages.is_empty() else {}
		_check(str(last.get("type", "")) == "cutscene", "the boat mission ends on a cutscene")
		_check(str(last.get("target", "")) == "boat_1971", "the cutscene plays at the boat")


## Phase 18b: the three-step car order.
func _test_theft_chain() -> void:
	var script: GDScript = load("res://scripts/vehicles/car_theft.gd")
	if script == null or not script.can_instantiate():
		_check(false, "car_theft.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(int(consts.get("PAYOUT", 0)) > 0, "a delivered car pays")
	_check(float(consts.get("YARD_RADIUS", 0.0)) > 1.0, "the yard has a size")
	_check(float(consts.get("COOLDOWN", 0.0)) > 0.0, "the fence takes a break between orders")
	var impound: Vector3 = consts.get("IMPOUND", Vector3.ZERO)
	var fence: Vector3 = consts.get("FENCE", Vector3.ZERO)
	_check(impound.distance_to(fence) > 10.0, "the impound lot is a drive away from the yard")
	var theft: Node = script.new()
	if theft != null:
		theft.call("set_chapter", "chapter_1952")
		_check(str(theft.call("stage")) == "idle", "the fence starts idle")
		_check(not bool(theft.call("is_active")), "no order runs at spawn")
		_check(str(theft.call("get_prompt")).contains(str(consts.get("PAYOUT", 0))),
			"the prompt names the payout")
		theft.free()


## Phase 18c: 2024's three small authorities.
func _test_city_police() -> void:
	var script: GDScript = load("res://scripts/systems/city_police.gd")
	if script == null or not script.can_instantiate():
		_check(false, "city_police.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(int(consts.get("SPEED_LIMIT", 0)) > 0, "there is a speed limit")
	_check(int(consts.get("SPEED_FINE", 0)) > 0, "speeding costs taka")
	_check(int(consts.get("COURT_FINE", 0)) > 0, "the mobile court costs taka")
	var police: Node = script.new()
	if police != null:
		police.call("set_chapter", "chapter_1952")
		_check(not bool(police.call("is_on_duty")), "no city police before 2024")
		police.call("set_chapter", "chapter_2024")
		_check(bool(police.call("is_on_duty")), "the city police work in 2024")
		_check(str(police.call("get_prompt")).length() > 0, "the loudspeaker has a prompt")
		_check(int(police.call("fines")) == 0, "nobody has been fined yet")
		var sergeant: Vector3 = police.call("sergeant_position")
		var court: Vector3 = police.call("court_position")
		_check(sergeant.distance_to(court) > 5.0, "the court and the crossing are apart")
		police.free()


## Phase 19a: the boat is a vehicle, not scenery.
func _test_boat() -> void:
	var script: GDScript = load("res://scripts/vehicles/boat.gd")
	if script == null or not script.can_instantiate():
		_check(false, "boat.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("DRAG", 0.0)) > 0.0, "the hull has water drag")
	_check(float(consts.get("FLOAT_Y", 0.0)) > 0.0, "the hull floats above the water plane")
	var low: Vector2 = consts.get("RIVER_MIN", Vector2.ZERO)
	var high: Vector2 = consts.get("RIVER_MAX", Vector2.ZERO)
	_check(low.y < high.y, "the river has a length")
	_check(low.x < high.x, "the river has a width")
	_check(low.y < -35.0, "the far bank is across a real stretch of water")
	var near_drop: Vector3 = consts.get("NEAR_BANK_DROP", Vector3.ZERO)
	var far_drop: Vector3 = consts.get("FAR_BANK_DROP", Vector3.ZERO)
	_check(near_drop.distance_to(far_drop) > 15.0, "there are two banks to land on")
	var boat: Node = script.new()
	if boat != null:
		_check(not bool(boat.call("is_rowing")), "nobody is at the oars at spawn")
		_check(str(boat.call("get_prompt")).length() > 0, "the boat has a prompt")
		boat.free()


## Phase 19b: the archive knows how much is missing.
func _test_archive_gallery() -> void:
	var gallery: Array = HistoricalArchive.get_gallery()
	_check(gallery.size() == HistoricalArchive.DOCUMENT_IDS.size(),
		"the gallery lists every record")
	_check(gallery.size() >= 20, "the gallery is a real checklist")
	var on_disk := 0
	var dir := DirAccess.open("res://data/documents")
	if dir != null:
		for name in dir.get_files():
			if name.ends_with(".json"):
				on_disk += 1
				_check(name.get_basename() in HistoricalArchive.DOCUMENT_IDS,
					"the gallery knows " + name.get_basename())
	_check(on_disk == gallery.size(), "the gallery matches data/documents/")
	var progress: Dictionary = HistoricalArchive.get_gallery_progress()
	_check(int(progress.get("total", 0)) == gallery.size(), "the counter totals the gallery")
	_check(int(progress.get("collected", 0)) <= int(progress.get("total", 1)),
		"nobody can collect more than exists")
	var ordered := true
	var seen_chapters: Array = []
	for entry in gallery:
		var chapter := str(entry.get("chapter_id", ""))
		if chapter == "":
			ordered = false
		if not seen_chapters.has(chapter):
			seen_chapters.append(chapter)
	_check(ordered, "every record belongs to a chapter")
	_check(seen_chapters == HistoricalArchive.chapter_order(),
		"the gallery runs in chapter order")
	_check(str(HistoricalArchive.chapter_of_document("document_1971_radio")) == "chapter_1971",
		"the year in the id picks the chapter")
	_check(str(HistoricalArchive.chapter_year("chapter_1971")) == "1971",
		"the chapter heading is a year")
	for entry in gallery:
		if bool(entry.get("collected", false)):
			_check(not HistoricalArchive.get_document(str(entry.get("document_id", ""))).is_empty(),
				"a collected record still opens")


## Phase 19c: the crossing light.
func _test_traffic_signal() -> void:
	var script: GDScript = load("res://scripts/systems/traffic_signal.gd")
	if script == null or not script.can_instantiate():
		_check(false, "traffic_signal.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("RED_SECONDS", 0.0)) > 0.0, "the lamp stays red a while")
	_check(float(consts.get("STOP_LINE", 0.0)) > 1.0, "there is a stop line")
	var light: Node = script.new()
	if light != null:
		light.set("position", Vector3(9.0, 0.0, 2.0))
		light.call("force_phase", "red")
		_check(bool(light.call("is_red")), "the light can be red")
		_check(float(light.call("phase_time_left")) > 0.0, "a red light has time left")
		light.call("force_phase", "green")
		_check(str(light.call("phase")) == "green", "the light can be green")
		_check(not bool(light.call("is_red")), "green is not red")
		light.call("force_phase", "yellow")
		_check(str(light.call("phase")) == "yellow", "the light can be amber")
		_check(bool(light.call("is_at_stop_line", Vector3(9.0, 0.0, 4.0))),
			"a car at the junction is over the line")
		_check(not bool(light.call("is_at_stop_line", Vector3(24.0, 0.0, 4.0))),
			"a car down the road is not")
		light.free()


## Phase 19c: the bus runs between two shelters.
func _test_bus_stop() -> void:
	var script: GDScript = load("res://scripts/systems/bus_stop.gd")
	if script == null or not script.can_instantiate():
		_check(false, "bus_stop.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(int(consts.get("FARE", 0)) > 0, "the bus charges a fare")
	_check(float(consts.get("RIDE_TIME", 0.0)) > 0.0, "the ride takes a moment")
	var stops: Array = consts.get("STOPS", [])
	_check(stops.size() == 2, "the route has two ends")
	if stops.size() == 2:
		var near_end: Vector3 = stops[0]
		var far_end: Vector3 = stops[1]
		_check(near_end.distance_to(far_end) > 10.0,
			"the two shelters are across the map")
	var bus: Node = script.new()
	if bus != null:
		var first: Vector3 = bus.call("destination")
		bus.set("stop_index", 1)
		var second: Vector3 = bus.call("destination")
		_check(first.distance_to(second) > 10.0, "each end sends you to the other")
		_check(not bool(bus.call("is_riding")), "nobody is on the bus at spawn")
		_check(str(bus.call("get_prompt")).contains(str(consts.get("FARE", 0))),
			"the prompt names the fare")
		bus.free()


## Phase 19d: the scale runs to five and the top of it is loud.
func _test_heat_scale() -> void:
	var script: GDScript = load("res://scripts/combat/pursuit_director.gd")
	if script == null:
		_check(false, "pursuit_director.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(int(consts.get("MAX_WANTED", 0)) == 5, "the wanted scale runs to five")
	_check(int(consts.get("ROADBLOCK_LEVEL", 0)) == 4, "roadblocks start at four stars")
	_check(int(consts.get("ROADBLOCK_GUARDS", 0)) >= 2, "a roadblock has guards")
	_check(float(consts.get("ROADBLOCK_AHEAD", 0.0)) > 10.0, "the roadblock is set ahead")
	_check(int(consts.get("SPOTLIGHT_LEVEL", 0)) == 5, "the beam calls the wave at five")
	_check(float(consts.get("SPOTLIGHT_HOLD", 0.0)) > 0.0, "holding the beam takes time")
	var hud_script: GDScript = load("res://scripts/ui/hud.gd")
	_check(hud_script != null, "the hud still loads with five stars")


## Phase 19c: a hand-shown paper-pass opens the barrier.
func _test_checkpost_papers() -> void:
	var script: GDScript = load("res://scripts/vehicles/police_checkpost.gd")
	if script == null or not script.can_instantiate():
		_check(false, "police_checkpost.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("PAPER_GRACE", 0.0)) > 5.0, "papers buy a real window")
	_check(int(consts.get("PAPER_MAX_HEAT", 0)) >= 1, "papers work with a small heat")
	var post: Node = script.new()
	if post != null:
		_check(float(post.call("paper_grace")) == 0.0, "no paper-pass before you show one")
		post.free()


## Phase 20: the beacon on the far bank is cold until somebody lights it.
func _test_signal_fire() -> void:
	var script: GDScript = load("res://scripts/systems/signal_fire.gd")
	if script == null or not script.can_instantiate():
		_check(false, "signal_fire.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(str(consts.get("TARGET_ID", "")) == "signal_fire", "the fire answers the mission target")
	var fire: Node = script.new()
	if fire != null:
		_check(not bool(fire.call("is_lit")), "the beacon is cold at the start")
		_check(str(fire.call("get_prompt")).length() > 0, "the beacon has a prompt")
		fire.call("light")
		_check(bool(fire.call("is_lit")), "the beacon lights")
		_check(str(fire.call("get_prompt")) != "", "a burning beacon still has a prompt")
		fire.free()
	for name in ["cutscene_1971_signal"]:
		_check(FileAccess.file_exists("res://data/cutscenes/%s.json" % name),
			"%s exists" % name)


## Phase 21a: a ferry carries crates and a launch carries a grudge.
func _test_ferry_and_patrol_boat() -> void:
	var ferry_script: GDScript = load("res://scripts/vehicles/ferry.gd")
	if ferry_script == null or not ferry_script.can_instantiate():
		_check(false, "ferry.gd loads")
	else:
		var consts: Dictionary = ferry_script.get_script_constant_map()
		_check(int(consts.get("MAX_CARGO", 0)) >= 2, "the ferry holds cargo")
		_check(float(consts.get("FERRY_SPEED", 0.0)) > 0.0, "the ferry moves")
		var ferry: Node = ferry_script.new()
		if ferry != null:
			_check(int(ferry.call("cargo_count")) == 0, "the ferry starts empty")
			_check(not bool(ferry.call("is_full")), "an empty ferry is not full")
			_check(bool(ferry.call("load_cargo", "medicine")), "medicine goes on the deck")
			_check(int(ferry.call("cargo_count")) == 1, "the crate is counted")
			_check(not bool(ferry.call("load_cargo", "passengers")), "unknown cargo is refused")
			for i in 5:
				ferry.call("load_cargo", "rice")
			_check(bool(ferry.call("is_full")), "the deck fills up")
			_check(int(ferry.call("cargo_count")) <= int(consts.get("MAX_CARGO", 0)),
				"cargo never exceeds the deck")
			_check(str(ferry.call("get_prompt")) != "", "a loaded ferry has a prompt")
			ferry.free()
	var patrol_script: GDScript = load("res://scripts/vehicles/patrol_boat.gd")
	if patrol_script == null or not patrol_script.can_instantiate():
		_check(false, "patrol_boat.gd loads")
	else:
		var consts: Dictionary = patrol_script.get_script_constant_map()
		_check(float(consts.get("FIRE_RANGE", 0.0)) > 0.0, "the launch has a range")
		_check(float(consts.get("HULL_DAMAGE", 0.0)) > 0.0, "the launch damages hulls")
		var director_script: GDScript = load("res://scripts/combat/pursuit_director.gd")
		var pursuit: Dictionary = director_script.get_script_constant_map()
		_check(int(pursuit.get("WATER_PATROL_LEVEL", 0)) >= 1, "any heat draws a launch")
		_check(int(pursuit.get("WATER_PATROL_MAX", 0)) >= 1, "there is a ceiling on launches")


## Phase 21b: a bought car is stored in the save and rebuilt later.
func _test_owned_vehicles() -> void:
	SaveSystem.forget_vehicle("test_owned")
	_check(not SaveSystem.has_owned_vehicle("test_owned"), "the test car is not owned yet")
	var spec := {"id": "test_owned", "kind": "car", "color": [0.4, 0.5, 0.6],
		"max_speed": 15.0, "health": 90.0, "upgrades": ["tires"]}
	SaveSystem.own_vehicle(spec)
	_check(SaveSystem.has_owned_vehicle("test_owned"), "buying stores the car")
	var stored: Array = SaveSystem.owned_vehicles()
	var found := false
	for entry in stored:
		if str((entry as Dictionary).get("id", "")) == "test_owned":
			found = true
			_check(float((entry as Dictionary).get("max_speed", 0.0)) == 15.0,
				"the spec keeps its speed")
	_check(found, "the saved car is in the list")
	# Buying the same id twice replaces instead of duplicating.
	var count_before := stored.size()
	SaveSystem.own_vehicle(spec)
	_check(SaveSystem.owned_vehicles().size() == count_before, "the same car is not doubled")
	SaveSystem.forget_vehicle("test_owned")
	_check(not SaveSystem.has_owned_vehicle("test_owned"), "the car can be sold")
	# The garage script knows its own limits and prices.
	var garage_script: GDScript = load("res://scripts/vehicles/owned_garage.gd")
	if garage_script == null:
		_check(false, "owned_garage.gd loads")
		return
	var consts: Dictionary = garage_script.get_script_constant_map()
	_check(int(consts.get("MAX_BAYS", 0)) >= 1, "the apron has bays")
	var garage: Node = garage_script.new()
	if garage != null:
		_check(garage.has_method("spec_of"), "a live car can be turned into a spec")
		_check(garage.has_method("repair_price"), "repairs have a price")
		_check(int(garage.call("parked_count")) == 0, "the apron is empty at the start")
		garage.free()


## Phase 21c: every chapter has a dial, and every station has a file.
func _test_radio_stations() -> void:
	var script: GDScript = load("res://scripts/systems/radio_station.gd")
	if script == null or not script.can_instantiate():
		_check(false, "radio_station.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	var stations: Dictionary = consts.get("STATIONS", {})
	_check(stations.size() >= 5, "every chapter has a dial")
	for chapter_id in stations:
		var list: Array = stations[chapter_id]
		_check(list.size() >= 1, "%s has a station" % chapter_id)
		for station in list:
			var path := "res://assets/audio/music/%s.wav" % str((station as Dictionary).get("track", ""))
			_check(FileAccess.file_exists(path), "%s exists" % path)
	var radio: Node = script.new()
	if radio != null:
		radio.call("set_chapter", "chapter_1971")
		_check(int(radio.call("station_count")) >= 1, "1971 has something on the dial")
		var first := str((radio.call("current_station") as Dictionary).get("name", ""))
		var second := str(radio.call("tune_next"))
		_check(second != "", "the dial turns")
		if int(radio.call("station_count")) > 1:
			_check(second != first, "the next station is a different one")
		_check(bool(radio.call("override_active")), "a tuned station outranks the score")
		radio.free()


## Phase 21c: the sliders speak 0..1 and the mixer hears decibels.
func _test_audio_volumes() -> void:
	AudioManager.set_bus_volume_linear("Music", 1.0)
	_check(AudioManager.bus_volume_linear("Music") > 0.9, "full volume is full")
	AudioManager.set_bus_volume_linear("Music", 0.5)
	var half := AudioManager.bus_volume_linear("Music")
	_check(half > 0.4 and half < 0.6, "half volume is about half")
	AudioManager.set_bus_volume_linear("Music", 0.0)
	_check(AudioManager.bus_volume_linear("Music") <= 0.01, "zero is silence")
	AudioManager.set_bus_volume_linear("Music", 2.0)
	_check(AudioManager.bus_volume_linear("Music") <= 1.01, "the slider cannot exceed full")
	AudioManager.set_bus_volume_linear("Music", float(SaveSystem.get_setting("music_volume", 0.65)))
	SaveSystem.set_setting("music_volume", 0.3)
	_check(absf(float(SaveSystem.get_setting("music_volume", 1.0)) - 0.3) < 0.001,
		"the volume is remembered")
	AudioManager.apply_saved_volumes()
	_check(absf(AudioManager.bus_volume_linear("Music") - 0.3) < 0.08,
		"the saved volume is applied on boot")
	SaveSystem.set_setting("music_volume", 0.65)
	AudioManager.apply_saved_volumes()


## Phase 21d: photo mode opens, closes and knows its folder.
func _test_photo_mode() -> void:
	var script: GDScript = load("res://scripts/systems/photo_mode.gd")
	if script == null or not script.can_instantiate():
		_check(false, "photo_mode.gd loads")
		return
	var photo: Node = script.new()
	if photo != null:
		_check(not bool(photo.call("is_active")), "photo mode starts closed")
		_check(str(photo.call("photo_dir")) == "user://photos", "photos have a home")
		_check(bool(photo.call("toggle")), "F2 opens photo mode")
		_check(bool(photo.call("is_active")), "photo mode is open")
		photo.call("capture")
		_check(int(photo.call("photo_count")) >= 0, "a shot is counted or refused, never fatal")
		_check(not bool(photo.call("toggle")), "F2 closes photo mode")
		photo.free()


## Phase 22: four skies, and every chapter can roll them.
func _test_weather_states() -> void:
	var script: GDScript = load("res://scripts/systems/weather_system.gd")
	if script == null or not script.can_instantiate():
		_check(false, "weather_system.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	var skies: Dictionary = consts.get("WEATHERS", {})
	_check(skies.size() == 4, "the sky has four moods")
	for id in ["clear", "overcast", "rain", "storm"]:
		_check(skies.has(id), "%s is a sky" % id)
	var storm: Dictionary = skies.get("storm", {})
	var clear: Dictionary = skies.get("clear", {})
	_check(float(storm.get("rain", 0.0)) > float(clear.get("rain", 1.0)),
		"a storm rains more than a clear sky")
	_check(float(storm.get("scale", 1.0)) < float(clear.get("scale", 0.0)),
		"a storm is darker than a clear sky")
	var table: Dictionary = consts.get("CHAPTER_TABLE", {})
	_check(table.size() >= 5, "every chapter has a weather table")
	for chapter_id in table:
		var options: Array = table[chapter_id]
		_check(options.size() >= 2, "%s can change its sky" % chapter_id)
		for entry in options:
			_check(skies.has(str(entry)), "%s rolls a real sky" % chapter_id)
	var weather: Node = script.new()
	if weather != null:
		_check(str(weather.call("current_weather")) == "clear", "the sky starts clear")
		weather.call("set_weather", "storm")
		_check(str(weather.call("current_weather")) == "storm", "the sky can turn")
		_check(bool(weather.call("is_raining")), "a storm rains")
		_check(bool(weather.call("is_storm")), "a storm is a storm")
		weather.call("set_weather", "banana")
		_check(str(weather.call("current_weather")) == "storm", "an unknown sky is ignored")
		_check(int((weather.call("weather_ids") as Array).size()) == 4, "four skies are listed")
		weather.free()
	# The clock must take the weather as a multiplier, not a rewrite.
	var clock_script: GDScript = load("res://scripts/systems/time_of_day.gd")
	var clock_consts: Dictionary = clock_script.get_script_constant_map()
	_check(clock_consts.has("SECONDS_PER_HOUR"), "the clock still owns the day")


## Phase 22: police pursue, then search, then forget.
func _test_search_states() -> void:
	var script: GDScript = load("res://scripts/combat/pursuit_director.gd")
	if script == null:
		_check(false, "pursuit_director.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("SIGHT_RANGE", 0.0)) > float(consts.get("ESCAPE_RANGE", 999.0)),
		"police can see further than they give up")
	_check(float(consts.get("SEARCH_TIME", 0.0)) > float(consts.get("SIGHT_LOST_TIME", 999.0)),
		"they search for longer than it takes to lose them")
	_check(float(consts.get("NIGHT_SIGHT_FACTOR", 1.0)) < 1.0, "night shortens their sight")
	var pursuit: Node = script.new()
	if pursuit != null:
		_check(str(pursuit.call("search_state")) == "clear", "nobody is looking at the start")
		_check(pursuit.call("last_known_position") is Vector3, "the last known position is a point")
		pursuit.free()


## Phase 22: the handbrake turns, the sights tighten.
func _test_drift_and_sights() -> void:
	var vehicle_script: GDScript = load("res://scripts/vehicles/vehicle.gd")
	var vehicle_consts: Dictionary = vehicle_script.get_script_constant_map()
	_check(float(vehicle_consts.get("DRIFT_STEER_BOOST", 1.0)) > 1.5,
		"a handbrake turns faster than a steering wheel")
	_check(float(vehicle_consts.get("DRIFT_SPEED_FLOOR", 1.0)) < 1.0,
		"a drift scrubs speed")
	var combat_script: GDScript = load("res://scripts/player/player_combat.gd")
	var combat_consts: Dictionary = combat_script.get_script_constant_map()
	_check(float(combat_consts.get("ADS_ASSIST_DOT", 0.0)) > float(combat_consts.get("AIM_ASSIST_DOT", 1.0)),
		"aimed shots are tighter than hip fire")
	_check(float(combat_consts.get("ADS_DAMAGE_BONUS", 1.0)) > 1.0, "aimed shots hit harder")


## Phase 22: the phone has four screens and says something on each.
func _test_phone_tabs() -> void:
	var script: GDScript = load("res://scripts/ui/phone_ui.gd")
	if script == null or not script.can_instantiate():
		_check(false, "phone_ui.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	var tabs: Array = consts.get("TABS", [])
	_check(tabs.size() == 4, "the phone has four screens")
	for name in ["map", "radio", "gallery", "info"]:
		_check(tabs.has(name), "%s is a phone screen" % name)
	var phone: Node = script.new()
	if phone != null:
		_check(str(phone.call("tab_name")) == "map", "the phone opens on the map")
		_check(not bool(phone.call("is_open")), "the phone starts in the pocket")
		phone.free()


## Phase 22: the sky has birds in it.
func _test_ambient_life() -> void:
	var script: GDScript = load("res://scripts/systems/ambient_life.gd")
	if script == null:
		_check(false, "ambient_life.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(int(consts.get("BIRD_COUNT", 0)) >= 8, "there are birds in the sky")
	_check(float(consts.get("MAX_HEIGHT", 0.0)) > float(consts.get("MIN_HEIGHT", 999.0)),
		"birds fly at different heights")


## Phase 23: a wall in front of you is worth more than a guard.
func _test_cover_system() -> void:
	var script: GDScript = load("res://scripts/player/cover_system.gd")
	if script == null or not script.can_instantiate():
		_check(false, "cover_system.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("COVER_MULTIPLIER", 1.0)) < 0.5, "cover soaks most of a hit")
	_check(float(consts.get("COVER_RANGE", 0.0)) > 1.0, "cover reaches past the player")
	_check(int(consts.get("DIRECTIONS", 0)) >= 4, "cover is probed in every direction")
	var cover: Node = script.new()
	if cover != null:
		_check(not bool(cover.call("is_in_cover")), "cover starts off")
		_check(absf(float(cover.call("damage_multiplier")) - 1.0) < 0.001,
			"no cover, full damage")
		cover.free()


## Phase 23: six kinds of machine, each with its own numbers.
func _test_vehicle_kinds() -> void:
	var script: GDScript = load("res://scripts/vehicles/vehicle.gd")
	if script == null:
		_check(false, "vehicle.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	var kinds: Dictionary = consts.get("KIND_STATS", {})
	_check(kinds.size() >= 6, "the street has six kinds of machine")
	for kind in ["car", "rickshaw", "jeep", "bike", "cng", "truck"]:
		_check(kinds.has(kind), "%s is a machine" % kind)
		var stats: Dictionary = kinds.get(kind, {})
		_check(float(stats.get("max_speed", 0.0)) > 0.0, "%s can move" % kind)
		_check(float(stats.get("max_health", 0.0)) > 0.0, "%s can take a hit" % kind)
	var bike: Dictionary = kinds.get("bike", {})
	var truck: Dictionary = kinds.get("truck", {})
	_check(float(bike.get("max_speed", 0.0)) > float(truck.get("max_speed", 99.0)),
		"the bike is the quickest thing on the road")
	_check(float(truck.get("max_health", 0.0)) > float(bike.get("max_health", 999.0)),
		"the truck is the heaviest")
	var showroom_script: GDScript = load("res://scripts/vehicles/showroom.gd")
	var showroom_consts: Dictionary = showroom_script.get_script_constant_map()
	var pads: Array = showroom_consts.get("KINDS", [])
	_check(pads.size() == 3, "three machines are on the pads")
	for kind in pads:
		_check(kinds.has(str(kind)), "the showroom only spawns real machines")


## Phase 23: rain takes grip off the road.
func _test_wet_roads() -> void:
	var script: GDScript = load("res://scripts/systems/weather_system.gd")
	var consts: Dictionary = script.get_script_constant_map()
	var grip: Dictionary = consts.get("GRIP", {})
	_check(grip.size() >= 4, "every sky has a grip")
	_check(float(grip.get("storm", 1.0)) < float(grip.get("rain", 0.0)),
		"a storm is slippier than rain")
	_check(float(grip.get("rain", 1.0)) < float(grip.get("clear", 0.0)),
		"rain is slippier than a dry road")
	var weather: Node = script.new()
	if weather != null:
		_check(absf(float(weather.call("grip_factor")) - 1.0) < 0.001, "a clear road has grip")
		weather.call("set_weather", "storm")
		_check(float(weather.call("grip_factor")) < 0.7, "a storm takes grip away")
		weather.call("set_weather", "clear")
		_check(absf(float(weather.call("grip_factor")) - 1.0) < 0.001, "the road dries")
		weather.free()


## Phase 23: each protagonist arrives with their own kit and station.
func _test_character_profiles() -> void:
	var script: GDScript = load("res://scripts/player/character_system.gd")
	if script == null:
		_check(false, "character_system.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	var profiles: Dictionary = consts.get("PROFILES", {})
	_check(profiles.size() >= 5, "every protagonist has a profile")
	var weapons: Dictionary = (load("res://scripts/player/player_combat.gd") as GDScript).get_script_constant_map().get("WEAPONS", {})
	for character_id in profiles:
		var profile: Dictionary = profiles[character_id]
		for key in ["weapon", "rounds", "station", "role"]:
			_check(profile.has(key), "%s has a %s" % [character_id, key])
		var weapon := str(profile.get("weapon", ""))
		_check(weapon == "" or weapons.has(weapon), "%s carries a real weapon" % character_id)
		_check(int(profile.get("rounds", -1)) >= 0, "%s starts with real rounds" % character_id)
		_check(str(profile.get("role", "")) != "", "%s has a role" % character_id)
	_check(consts.has("DEFAULT_PROFILE"), "an unknown character still gets a profile")


## Phase 17a: the blackout drill dims the sky and schedules itself.
func _test_blackout_drill() -> void:
	var script: GDScript = load("res://scripts/systems/blackout_drill.gd")
	if script == null or not script.can_instantiate():
		_check(false, "blackout_drill.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("DURATION", 0.0)) > 5.0, "a blackout lasts a few seconds")
	_check(float(consts.get("SHELTER_RADIUS", 0.0)) > 1.0, "shelter has a radius")
	_check(float(consts.get("OPEN_RADIUS", 0.0)) > 0.0, "the open country starts somewhere")
	var drill: Node = script.new()
	if drill != null:
		drill.call("set_chapter", "chapter_1971")
		_check(not bool(drill.call("is_blackout_active")), "no drill runs at spawn")
		drill.call("start_drill")
		_check(bool(drill.call("is_blackout_active")), "a drill can be started")
		_check(float(drill.call("time_left")) > 0.0, "the drill has a clock")
		drill.call("end_drill")
		_check(not bool(drill.call("is_blackout_active")), "the all-clear ends the drill")
		drill.free()
	var clock_script: GDScript = load("res://scripts/systems/time_of_day.gd")
	if clock_script != null and clock_script.can_instantiate():
		var clock: Node = clock_script.new()
		clock.call("set_dimmed", true)
		_check(bool(clock.get("dimmed")), "the clock can be dimmed for a blackout")
		_check(float(clock.call("night_factor")) <= 1.0, "the night factor stays in range")
		clock.free()


## Phase 17a: a foot patrol walks the perimeter and can spot the player.
func _test_patrol_squad() -> void:
	var script: GDScript = load("res://scripts/npc/patrol_squad.gd")
	if script == null or not script.can_instantiate():
		_check(false, "patrol_squad.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(int(consts.get("MEMBERS", 0)) >= 2, "a patrol is a squad, not one man")
	_check(float(consts.get("SPOT_RADIUS", 0.0)) > 0.0, "the patrol has eyes")
	_check(float(consts.get("STEP_SPEED", 0.0)) > 0.0, "the patrol walks")
	var squad: Node = script.new()
	if squad != null:
		squad.call("set_chapter", "chapter_1952")
		_check(not bool(squad.call("is_on_duty")), "the patrol stays home outside 1971")
		squad.call("set_chapter", "chapter_1971")
		_check(bool(squad.call("is_on_duty")), "the patrol walks in 1971")
		squad.free()


## Phase 17b: the yard buys hot cars at a price per kind.
func _test_chop_shop() -> void:
	var script: GDScript = load("res://scripts/vehicles/chop_shop.gd")
	if script == null or not script.can_instantiate():
		_check(false, "chop_shop.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("YARD_RADIUS", 0.0)) > 1.0, "the yard has a size")
	var shop: Node = script.new()
	if shop != null:
		_check(str(shop.call("get_prompt")).length() > 0, "the yard has a prompt")
		_check(int(shop.call("price_for", "car")) > 0, "a car is worth taka")
		_check(int(shop.call("price_for", "jeep")) > int(shop.call("price_for", "rickshaw")),
			"a jeep is worth more than a rickshaw")
		_check(int(shop.call("price_for", "submarine")) > 0,
			"an unknown kind still pays something")
		shop.free()


## Phase 17b: per-car upgrades stack, cap out and start clean.
func _test_vehicle_upgrades() -> void:
	var scene: PackedScene = load("res://scenes/vehicles/vehicle.tscn")
	if scene == null:
		_check(false, "vehicle.tscn loads for upgrades")
		return
	var car := scene.instantiate()
	_check(not bool(car.get("stolen")), "a lot car is not stolen")
	var top_speed: float = car.max_speed
	_check(bool(car.call("apply_upgrade", "engine")), "an engine can be fitted")
	_check(car.max_speed > top_speed, "the engine makes the car faster")
	_check(int(car.call("upgrade_level", "engine")) == 1, "the tier is recorded")
	car.call("apply_upgrade", "engine")
	_check(int(car.call("upgrade_level", "engine")) == 2, "a second tier fits")
	_check(not bool(car.call("apply_upgrade", "engine")), "the third tier is refused")
	_check(not bool(car.call("apply_upgrade", "wings")),
		"unknown upgrades are refused")
	var armour: float = car.max_health
	car.call("apply_upgrade", "armor")
	_check(car.max_health > armour, "armour raises the health pool")
	_check(car.health == car.max_health, "fitting armour repairs the car")
	car.free()


## Phase 17c: the 2024 side work has its own prices and routes.
func _test_2024_side_work() -> void:
	var delivery_script: GDScript = load("res://scripts/systems/delivery_job.gd")
	if delivery_script != null and delivery_script.can_instantiate():
		var consts: Dictionary = delivery_script.get_script_constant_map()
		_check(int(consts.get("PAY", 0)) > 0, "a delivery pays")
		_check(float(consts.get("TIME_LIMIT", 0.0)) > 0.0, "a delivery has a clock")
		var job: Node = delivery_script.new()
		job.call("set_chapter", "chapter_2024")
		_check(str(job.call("get_prompt")).contains(str(consts.get("PAY", 0))),
			"the delivery prompt names the pay")
		_check(not bool(job.call("is_job_active")), "no parcel is carried at spawn")
		_check((job.call("_spots") as Array).size() >= 2, "there is somewhere to deliver")
		job.free()
	else:
		_check(false, "delivery_job.gd loads")
	var metro_script: GDScript = load("res://scripts/systems/metro_station.gd")
	if metro_script != null and metro_script.can_instantiate():
		var consts: Dictionary = metro_script.get_script_constant_map()
		_check(int(consts.get("TICKET", 0)) > 0, "a metro ticket costs taka")
		var station: Node = metro_script.new()
		station.call("set_chapter", "chapter_1952")
		_check(not bool(station.get("visible")), "there is no metro in 1952")
		station.call("set_chapter", "chapter_2024")
		_check(bool(station.get("visible")), "the metro stands in 2024")
		station.free()
	else:
		_check(false, "metro_station.gd loads")
	var ride_script: GDScript = load("res://scripts/systems/rickshaw_ride.gd")
	if ride_script != null and ride_script.can_instantiate():
		var consts: Dictionary = ride_script.get_script_constant_map()
		_check(int(consts.get("FARE", 0)) > 0, "a rickshaw fare costs taka")
		var ride: Node = ride_script.new()
		_check(str(ride.call("get_prompt")).length() > 0, "the rickshaw has a prompt")
		ride.free()
	else:
		_check(false, "rickshaw_ride.gd loads")
	_check(ChapterManager.load_chapter_data("chapter_2024").get("missions", []).size() == 6,
		"2024 now runs six missions, the clock-tower heist last")
	_check(str(ChapterManager.load_chapter_data("chapter_2024").get("missions", [])[-1]) == "mission_2024_06",
		"the heist closes the 2024 chapter")


## Phase 16c: the 2024 chapter is complete data.
func _test_chapter_2024() -> void:
	var data: Dictionary = ChapterManager.load_chapter_data("chapter_2024")
	_check(not data.is_empty(), "chapter_2024 loads")
	_check(int(data.get("year", 0)) == 2024, "the 2024 chapter is dated 2024")
	_check(str(data.get("playable_character", "")) == "student_2024", "2024 has its own character")
	_check(FileAccess.file_exists("res://data/characters/student_2024.json"),
		"the 2024 character file exists")
	_check(str(data.get("intro_cutscene", "")) != "", "2024 opens with an intro cutscene")
	_check(ChapterManager.load_chapter_data("chapter_1971").get("next_chapter", "") == "chapter_2024",
		"1971 leads into 2024")
	for mission_id in data.get("missions", []):
		var path := "res://data/missions/%s.json" % str(mission_id)
		_check(FileAccess.file_exists(path), "%s exists" % path)
	for event_id in data.get("historical_events", []):
		var path := "res://data/historical_events/%s.json" % str(event_id)
		_check(FileAccess.file_exists(path), "%s exists" % path)
	var dialogue: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/dialogues/dialogue_2024_rickshaw.json"))
	_check(typeof(dialogue) == TYPE_DICTIONARY
		and str((dialogue as Dictionary).get("effect", "")) == "talk_to_2024_rickshaw",
		"the 2024 rickshaw dialogue drives the talk stage")


## Phase 15a: every era has its own synthesized theme.
func _test_music_tracks() -> void:
	for name in ["dhaka_morning", "camp_1971", "election_1970", "chase_theme", "city_2024"]:
		var path := "res://assets/audio/music/%s.wav" % name
		_check(ResourceLoader.exists(path), "%s exists" % path)
		var stream: Variant = load(path)
		_check(stream is AudioStreamWAV, "%s loads as a wav" % name)
	_check(AudioManager.current_music_path() is String, "the audio manager reports its theme")


## Phase 15b: the checkpost is wired and starts with the arm up.
func _test_checkpost() -> void:
	var script: GDScript = load("res://scripts/vehicles/police_checkpost.gd")
	if script == null or not script.can_instantiate():
		_check(false, "police_checkpost.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("TRIGGER_RADIUS", 0.0)) > 0.0, "the checkpost has a trigger radius")
	_check(float(consts.get("INSPECT_TIME", 0.0)) > 0.0, "the constable takes a moment to look")
	var post: Node = script.new()
	if post != null:
		_check(str(post.call("get_prompt")).length() > 0, "the checkpost has a prompt")
		_check(bool(post.call("is_barrier_open")), "the barrier starts up")
		post.free()


## Phase 14: the 1970 election chapter is complete data.
func _test_chapter_1970() -> void:
	var data: Dictionary = ChapterManager.load_chapter_data("chapter_1970")
	_check(not data.is_empty(), "chapter_1970 loads")
	_check(int(data.get("year", 0)) == 1970, "the 1970 chapter is dated 1970")
	_check(str(data.get("intro_cutscene", "")) != "", "1970 opens with an intro cutscene")
	_check(str(data.get("next_chapter", "")) == "chapter_1971", "1970 leads into 1971")
	_check(ChapterManager.load_chapter_data("chapter_1969").get(
		"next_chapter", "") == "chapter_1970", "1969 leads into 1970")
	for mission_id in data.get("missions", []):
		var path := "res://data/missions/%s.json" % str(mission_id)
		_check(FileAccess.file_exists(path), "%s exists" % path)
	for event_id in data.get("historical_events", []):
		var path := "res://data/historical_events/%s.json" % str(event_id)
		_check(FileAccess.file_exists(path), "%s exists" % path)
	var dialogue: Variant = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/dialogues/dialogue_1970_agent.json"))
	_check(typeof(dialogue) == TYPE_DICTIONARY
		and str((dialogue as Dictionary).get("effect", "")) == "talk_to_1970_agent",
		"the 1970 agent dialogue drives the talk stage")


## Phase 12: fares pay, tea costs, the safehouse has a prompt.
func _test_side_jobs() -> void:
	var fare_script: GDScript = load("res://scripts/vehicles/fare_stand.gd")
	if fare_script == null or not fare_script.can_instantiate():
		_check(false, "fare_stand.gd loads")
	else:
		var consts: Dictionary = fare_script.get_script_constant_map()
		_check(int(consts.get("PAY", 0)) > 0, "a fare pays taka")
		_check(float(consts.get("TIME_LIMIT", 0.0)) > 0.0, "a fare has a clock")
		var stand: Node = fare_script.new()
		if stand != null:
			_check(str(stand.call("get_prompt")).length() > 0, "the stand has a prompt")
			_check(not bool(stand.call("is_fare_active")), "no fare runs at spawn")
			stand.free()
	var tea_script: GDScript = load("res://scripts/systems/tea_stall.gd")
	if tea_script == null or not tea_script.can_instantiate():
		_check(false, "tea_stall.gd loads")
	else:
		var tea_consts: Dictionary = tea_script.get_script_constant_map()
		_check(int(tea_consts.get("PRICE", 0)) > 0, "tea has a price")
		var stall: Node = tea_script.new()
		if stall != null:
			_check(str(stall.call("get_prompt")).contains(str(tea_consts.get("PRICE", 0))),
				"the tea prompt names the price")
			stall.free()
	var rest_script: GDScript = load("res://scripts/systems/safehouse.gd")
	if rest_script == null or not rest_script.can_instantiate():
		_check(false, "safehouse.gd loads")
	else:
		var hut: Node = rest_script.new()
		if hut != null:
			_check(str(hut.call("get_prompt")).length() > 0, "the safehouse has a prompt")
			hut.free()


## Phase 11: the car lot sells a racer for taka.
func _test_car_dealer() -> void:
	var script: GDScript = load("res://scripts/vehicles/car_dealer.gd")
	if script == null or not script.can_instantiate():
		_check(false, "car_dealer.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(int(consts.get("PRICE", 0)) > 0, "the racer has a price")
	_check(float(consts.get("RACER_SPEED", 0.0)) > 13.0, "the racer is faster than street traffic")
	var dealer: Node = script.new()
	_check(dealer != null, "the car dealer can be created")
	if dealer != null:
		_check(str(dealer.call("get_prompt")).contains(str(consts.get("PRICE", 0))),
			"the prompt names the price")
		dealer.free()


## Phase 11: escape stages validate and ship inside the missions.
func _test_escape_stage() -> void:
	var mission_script: GDScript = load("res://scripts/missions/mission_system.gd")
	if mission_script == null or not mission_script.can_instantiate():
		_check(false, "mission_system.gd loads for escape validation")
		return
	var good := {
		"mission_id": "t", "title_key": "t",
		"stages": [{"objective_key": "o", "type": "escape", "duration": 12.0, "wanted": 2}],
	}
	_check(mission_script.validate_mission_data(good).is_empty(), "an escape stage validates")
	var bad := {
		"mission_id": "t", "title_key": "t",
		"stages": [{"objective_key": "o", "type": "escape"}],
	}
	_check(not mission_script.validate_mission_data(bad).is_empty(),
		"an escape stage without a duration is rejected")
	for name in ["mission_03", "mission_1971_03"]:
		var path := "res://data/missions/%s.json" % name
		var text := FileAccess.get_file_as_string(path)
		_check(text.contains("\"escape\""), "%s ends with an escape stage" % name)


## Phase 10: the spray garage, its fee and its repairs.
func _test_garage() -> void:
	var garage_script: GDScript = load("res://scripts/vehicles/spray_garage.gd")
	_check(garage_script != null and garage_script.can_instantiate(), "spray_garage.gd loads")
	CombatSystem.add_money(120)
	_check(CombatSystem.spend_money(60), "the garage fee can be paid")
	_check(not CombatSystem.spend_money(9999), "the garage refuses an empty wallet")
	_check(CombatSystem.money >= 0, "money never goes negative")
	var vehicle_scene: PackedScene = load("res://scenes/vehicles/vehicle.tscn")
	if vehicle_scene != null:
		var car := vehicle_scene.instantiate()
		car.take_damage(999.0)
		_check(bool(car.is_wrecked), "the car is a wreck before the booth")
		car.repaint(Color(0.2, 0.5, 0.8))
		_check(not bool(car.is_wrecked), "the booth repairs a wreck")
		_check(is_equal_approx(float(car.health), float(car.max_health)), "the booth refills the car")
		car.free()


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
					"cut_1952_1", "cut_1952_4", "dlg_kaloo_1", "dlg_fatema_1",
					"fight_enemies_progress", "hud_health", "touch_attack", "enemy_razakar",
					"mission_03_obj_2", "mission_1971_05_obj_1"]:
				_check(text.contains(key), "%s contains %s key" % [path, key])


## Phase 24: rooms you can walk into, one per kind of door.
func _test_interiors() -> void:
	var script: GDScript = load("res://scripts/world/interior_builder.gd")
	if script == null or not script.can_instantiate():
		_check(false, "interior_builder.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	var kinds: Array = consts.get("KINDS", [])
	_check(kinds.size() >= 2, "at least two kinds of interior")
	for kind in ["teahouse", "shop"]:
		_check(kinds.has(kind), "%s is a kind of interior" % kind)
	var size: Vector3 = consts.get("ROOM", Vector3.ZERO)
	_check(size.x > 4.0 and size.y > 2.0 and size.z > 4.0, "a room is walkable")
	_check(float(consts.get("ROOM_SPACING", 0.0)) > size.z, "rooms do not overlap")
	var builder: Node3D = script.new()
	if builder == null:
		return
	var walker := Node3D.new()
	add_child(builder)
	add_child(walker)
	_check(builder.call("room_count") == 0, "rooms are built when a door is used")
	_check(not bool(builder.call("is_inside")), "nobody is inside yet")
	_check(not bool(builder.call("enter", walker, "mansion", Vector3.ZERO)),
		"an unknown kind of room stays shut")
	var back := Vector3(1.0, 0.0, 2.0)
	_check(bool(builder.call("enter", walker, "teahouse", back)), "the door opens")
	_check(bool(builder.call("is_inside")), "the player is inside")
	_check(builder.call("room_count") == 1, "the room was built once")
	_check(str(builder.call("current_kind")) == "teahouse", "inside the tea stall")
	_check(builder.call("return_position") == back, "the pavement is remembered")
	_check(walker.global_position.distance_to(Vector3(150.0, 0.3, -2.4)) < 0.5,
		"the player stands in the doorway")
	builder.call("exit_room", walker)
	_check(not bool(builder.call("is_inside")), "back outside again")
	_check(walker.global_position == back, "and back on the pavement")
	builder.call("exit_room", walker)
	_check(true, "leaving twice is harmless")
	builder.queue_free()
	walker.queue_free()


## Phase 24: the doors on the street and the door out of the room.
func _test_interior_doors() -> void:
	var script: GDScript = load("res://scripts/world/building_door.gd")
	if script == null or not script.can_instantiate():
		_check(false, "building_door.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(str(consts.get("EXIT_KIND", "")) == "exit", "there is a door back out")
	var door: Node3D = script.new()
	if door != null:
		add_child(door)  # global_transform needs a tree to live in
		door.set("interior_kind", "teahouse")
		door.set("label_key", "place_teahouse")
		_check(str(door.call("get_prompt")) != "", "a door invites you in")
		_check(float(door.get("interact_distance")) > 0.0, "you can reach the door")
		var offset: Vector3 = door.call("_facing_offset")
		_check(offset.length() > 0.5, "the player is placed in front of the door")
		door.set("interior_kind", "exit")
		_check(str(door.call("get_prompt")) != "", "the exit door has a prompt too")
		door.queue_free()


## Phase 24: the safe in the clock-tower yard takes three seconds and calls
## the police.
func _test_heist_safe() -> void:
	var script: GDScript = load("res://scripts/systems/heist_safe.gd")
	if script == null or not script.can_instantiate():
		_check(false, "heist_safe.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("CRACK_TIME", 0.0)) >= 1.0, "cracking takes real time")
	_check(str(consts.get("TARGET_ID", "")) == "heist_safe", "the mission knows the safe")
	var safe: Node3D = script.new()
	if safe != null:
		_check(not bool(safe.call("is_open")), "the safe starts shut")
		_check(not bool(safe.call("is_cracking")), "and nobody is working it")
		safe.call("interact", null)
		_check(bool(safe.call("is_cracking")), "a press starts the work")
		safe.call("interact", null)
		_check(absf(float(safe.call("progress"))) < 0.5, "a second press is ignored")
		_check(str(safe.call("get_prompt")).length() > 0, "the prompt counts down")
		safe.free()


## Phase 24: traffic obeys the light and honks at the player.
func _test_traffic_rules() -> void:
	var script: GDScript = load("res://scripts/vehicles/vehicle.gd")
	if script == null:
		_check(false, "vehicle.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("SIGNAL_STOP_RANGE", 0.0)) > 3.0, "traffic sees a light in time")
	_check(float(consts.get("HONK_RANGE", 0.0)) > 1.0, "a driver honks up close")
	_check(float(consts.get("HONK_COOLDOWN", 0.0)) > 1.0, "but not every frame")
	var car: Node3D = script.new()
	if car != null:
		_check(int(car.call("honk_count")) == 0, "nobody has honked yet")
		car.set("autopilot", true)
		_check(bool(car.get("autopilot")), "the car is a traffic car")
		car.free()


## Phase 24: the new verbs reach the phone, the cover system and the pad.
func _test_pad_and_touch() -> void:
	for action in ["cover", "phone", "handbrake", "attack", "interact"]:
		_check(InputMap.has_action(action), "the %s action exists" % action)
	var manager := InputManager
	manager.cover_pressed = true
	_check(manager.consume_cover(), "a touch press reaches cover")
	_check(not manager.consume_cover(), "and is drained once")
	manager.phone_pressed = true
	_check(manager.consume_phone(), "a touch press reaches the phone")
	_check(not manager.consume_phone(), "and is drained once")
	var pad_actions: int = 0
	for action in ["attack", "block", "interact", "jump", "cover", "phone", "handbrake", "pause"]:
		for event in InputMap.action_get_events(action):
			if event is InputEventJoypadButton:
				pad_actions += 1
				break
	_check(pad_actions >= 6, "the pad can do the new verbs")
	var touch: PackedScene = load("res://scenes/ui/touch_controls.tscn")
	_check(touch != null, "touch controls load")
	if touch != null:
		var panel: Node = touch.instantiate()
		_check(panel.get_node_or_null("CoverButton") != null, "there is a cover button")
		_check(panel.get_node_or_null("PhoneButton") != null, "there is a phone button")
		panel.free()


## Phase 25: the automatic rifle and the shotgun.
func _test_new_guns() -> void:
	var script: GDScript = load("res://scripts/player/player_combat.gd")
	if script == null or not script.can_instantiate():
		_check(false, "player_combat.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	var weapons: Dictionary = consts.get("WEAPONS", {})
	_check(weapons.size() >= 5, "the armoury has five kinds of weapon")
	var shotgun: Dictionary = weapons.get("shotgun", {})
	_check(int(shotgun.get("pellets", 0)) >= 6, "the shotgun throws a pattern")
	_check(float(shotgun.get("spread", 0.0)) > 1.0, "and the pattern spreads")
	_check(float(shotgun.get("cooldown", 0.0)) > 0.5, "but it is slow to cycle")
	_check(float(shotgun.get("falloff", 1.0)) < 1.0, "pellets lose bite with distance")
	var rifle: Dictionary = weapons.get("auto_rifle", {})
	_check(bool(rifle.get("auto", false)), "the automatic rifle holds down")
	_check(float(rifle.get("cooldown", 1.0)) < 0.2, "and cycles fast")
	_check(float(rifle.get("damage", 0.0)) < float(weapons.get("rifle", {}).get("damage", 0.0)),
		"each round is weaker than the rifle's")
	var pattern: Array = consts.get("PELLET_YAW", [])
	_check(pattern.size() >= 8, "the pattern has eight pellets")
	var sane := true
	for value in pattern:
		if absf(float(value)) > 1.0:
			sane = false
	_check(sane, "the pattern stays inside the spread")
	_check(float(consts.get("FULL_DAMAGE_RANGE", 0.0)) > 0.0, "close range is full damage")
	var combat: Node = script.new()
	if combat != null:
		var stats: Dictionary = combat.call("weapon_stats", "shotgun")
		_check(int(stats.get("pellets", 0)) == int(shotgun.get("pellets", 0)),
			"weapon_stats answers for the shotgun")
		_check(int(combat.get("last_hits")) == 0, "nothing has been hit yet")
		_check(int(combat.get("shots")) == 0, "and nothing has been fired")
		combat.free()


## Phase 25: brake lights, weight transfer and tyre smoke.
func _test_car_feedback() -> void:
	var script: GDScript = load("res://scripts/vehicles/vehicle.gd")
	if script == null or not script.can_instantiate():
		_check(false, "vehicle.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("SMOKE_INTERVAL", 0.0)) > 0.0, "smoke has a cadence")
	_check(float(consts.get("TILT_MAX", 0.0)) > 0.0, "the body leans a little")
	var car: Node3D = script.new()
	if car == null:
		return
	_check(not bool(car.call("brake_lights_on")), "the lights start out")
	_check(absf(float(car.call("model_tilt"))) < 0.001, "and the car sits level")
	car.set("speed", 9.0)
	car.call("update_feedback", 0.05)
	_check(not bool(car.call("brake_lights_on")), "power means no brake lights")
	car.set("speed", 2.0)
	car.call("update_feedback", 0.05)
	_check(bool(car.call("brake_lights_on")), "slowing lights them up")
	car.set("speed", 2.0)
	car.call("update_feedback", 0.05)
	# The tilt lives on the model, which only exists once the body is built.
	var body := Node3D.new()
	car.set("_model", body)
	car.set("speed", 8.0)
	car.call("update_feedback", 0.05)
	_check(absf(float(car.call("model_tilt"))) > 0.0, "the body takes the weight")
	body.free()
	_check(int(car.call("smoke_puff_count")) == 0, "no smoke until the rear slides")
	car.free()


## Phase 26: lanes, queues, overtaking and why a car is standing still.
func _test_traffic_lanes() -> void:
	var script: GDScript = load("res://scripts/vehicles/vehicle.gd")
	if script == null or not script.can_instantiate():
		_check(false, "vehicle.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(float(consts.get("LANE_OFFSET", 0.0)) > 0.5, "traffic keeps a lane")
	_check(float(consts.get("QUEUE_GAP", 0.0)) > 2.0, "there is room to queue")
	_check(float(consts.get("OVERTAKE_SECONDS", 0.0)) > 1.0, "a pass takes a moment")
	_check(float(consts.get("CROSSING_RANGE", 0.0)) > 2.0, "cars see a crossing early")
	var car: Node3D = script.new()
	if car == null:
		return
	car.set("autopilot", true)
	_check(absf(float(car.call("lane_offset")) - float(consts.get("LANE_OFFSET"))) < 0.001,
		"an autopilot car sits in its lane")
	_check(str(car.call("yield_reason")) == "", "and is not waiting for anything")
	_check(not bool(car.call("is_overtaking")), "and is not passing anybody")
	car.set("autopilot", false)
	_check(absf(float(car.call("lane_offset"))) < 0.001, "a parked car has no lane")
	car.free()


## Phase 26: the zebra knows when somebody is on it.
func _test_crossing() -> void:
	var script: GDScript = load("res://scripts/world/pedestrian_crossing.gd")
	if script == null or not script.can_instantiate():
		_check(false, "pedestrian_crossing.gd loads")
		return
	var consts: Dictionary = script.get_script_constant_map()
	_check(int(consts.get("STRIPE_COUNT", 0)) >= 4, "the zebra has stripes")
	_check(float(consts.get("RADIUS", 0.0)) > 1.0, "the crossing has a width")
	var crossing: Node3D = script.new()
	if crossing == null:
		return
	add_child(crossing)
	_check(not bool(crossing.call("is_occupied")), "an empty crossing is clear")
	_check(int(crossing.call("occupant_count")) == 0, "with nobody on it")
	var walker := Node3D.new()
	walker.add_to_group("pedestrian")
	add_child(walker)
	walker.global_position = crossing.global_position + Vector3(0.0, 0.0, 1.0)
	_check(bool(crossing.call("is_occupied")), "a pedestrian is seen")
	walker.global_position = crossing.global_position + Vector3(0.0, 0.0, 20.0)
	_check(not bool(crossing.call("is_occupied")), "and the crossing clears again")
	walker.queue_free()
	crossing.queue_free()
