extends Node
## Bot playthrough: boots the real menu and game scenes, then finishes
## every mission of both chapters through the same input path a player
## uses (InputManager interact -> nearest Interactable -> dialogue /
## cutscene). Teleports between targets; does not test pathfinding.
##   godot --headless --path . res://tests/playthrough.tscn
## WARNING: resets the local save.

const GAME := preload("res://scenes/main/game.tscn")
const MENU := preload("res://scenes/main/main_menu.tscn")

var _failures := 0


func _ready() -> void:
	SaveSystem.reset_progress()
	for locale in ["en", "bn"]:
		TranslationServer.set_locale(locale)
		for key in ["menu_new_game", "mission_01_title", "dlg_abdul_1", "cut_1952_1"]:
			_check(tr(key) != key, "%s translation for %s" % [locale, key])

	_check_all_strings()

	var menu: Node = MENU.instantiate()
	add_child(menu)
	await _frames(3)
	_check(menu.get_script() != null and menu.new_game_button.pressed.get_connections().size() > 0,
		"main menu buttons are connected")
	menu.queue_free()
	await _frames(2)

	await _play_chapter("chapter_1952")
	await _play_chapter("chapter_1971")

	print("PLAYTHROUGH: %d failures" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Every CSV row must survive import in full (catches unquoted commas).
func _check_all_strings() -> void:
	for locale in ["en", "bn"]:
		TranslationServer.set_locale(locale)
		var file := FileAccess.open("res://localization/%s.csv" % locale, FileAccess.READ)
		file.get_csv_line()  # header
		while not file.eof_reached():
			var row := file.get_csv_line()
			if row.size() < 2:
				continue
			_check(row.size() == 2, "%s.csv %s has an unquoted comma" % [locale, row[0]])
			_check(tr(row[0]) == row[1].c_unescape(), "%s string %s matches CSV" % [locale, row[0]])


func _play_chapter(chapter_id: String) -> void:
	SaveSystem.set_current_chapter(chapter_id)
	SaveSystem.clear_active_mission()
	var chapter: Dictionary = ChapterManager.load_chapter_data(chapter_id)
	var spawn: Array = chapter.get("spawn", [0.0, 0.5, 8.0])
	SaveSystem.set_player_position(Vector3(spawn[0], spawn[1], spawn[2]))
	var game: Node = GAME.instantiate()
	add_child(game)
	await _frames(10)
	if chapter_id == "chapter_1952":
		_check(CutscenePlayer.is_playing, "1952 intro plays on a new game")
	CutscenePlayer.skip()
	_check(game.player.global_position.y > -1.0, chapter_id + ": player stands on the ground")

	_check(not game.hud.get_node("Control/LetterboxTop").visible, "letterbox hidden in gameplay")
	_check(game.hud.chapter_label.visible and game.hud.mission_title_label.visible, "HUD shows chapter and mission")

	for mission_id in chapter.get("missions", []):
		var guard := 0
		while not SaveSystem.is_mission_complete(mission_id) and guard < 6:
			guard += 1
			_check(MissionSystem.active_mission_id == mission_id, "%s is the active mission" % mission_id)
			await _do_stage(game, MissionSystem._active_stage())
		_check(SaveSystem.is_mission_complete(mission_id), "%s completes" % mission_id)
		if not SaveSystem.is_mission_complete(mission_id):
			break
		print("OK mission " + str(mission_id))
		game.hud.hide_info()
	game.queue_free()
	await _frames(3)


func _do_stage(game: Node, stage: Dictionary) -> void:
	if stage.is_empty():
		return
	var marker: Array = stage.get("marker_position", [0.0, 0.0, 0.0])
	var target := Vector3(marker[0], 0.5, marker[2])
	var type := str(stage.get("type", ""))
	if type == "eliminate":
		await _fight(game)
		return
	if type == "survive":
		await _hold_out(float(stage.get("duration", 10.0)))
		return
	if type == "reach":
		# Approach from the front (+Z) so walls do not push the bot away.
		game.player.global_position = target + Vector3(0, 0, float(stage.get("radius", 3.0)) - 0.2)
		await _frames(10)
		return
	if type == "talk":
		var npc := _npc_for_effect(str(stage.get("effect", "")))
		_check(npc != null, "an NPC offers " + str(stage.get("effect", "")))
		if npc == null:
			return
		npc.set_talking(true)  # stop wandering while the bot walks up
		target = npc.global_position + Vector3(0, 0.5, 1.0)
	else:
		target += Vector3(0, 0, 1.0 if str(stage.get("target", "")) != "notice_board" else -1.0)
	await get_tree().create_timer(0.3).timeout  # dialogue re-trigger guard
	game.player.global_position = target
	await _frames(5)
	InputManager.interact_pressed = true
	await _frames(5)
	var steps := 0
	while DialogueSystem.is_active and steps < 20:
		steps += 1
		var box: Node = game.get_node("DialogueUI").choices_box
		if box.visible:
			_check(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "mouse is free for choices")
			DialogueSystem.choose(0)
		else:
			DialogueSystem.advance()
		await _frames(2)
	var waited := 0.0
	while CutscenePlayer.is_playing and waited < 60.0:
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	await _frames(5)


## Phase 7: walk up to every hostile and punch until the stage is cleared.
## Heals between swings so a bad exchange cannot end the run — this bot
## tests mission logic, not player skill.
func _fight(game: Node) -> void:
	var waited := 0.0
	var empty_checks := 0
	while waited < 30.0:
		if CombatSystem.is_dead:
			await get_tree().create_timer(2.5).timeout
			waited += 2.5
			continue
		var enemies := _alive_enemies()
		if enemies.is_empty():
			empty_checks += 1
			if empty_checks > 10:
				return
			await _frames(2)
			waited += 0.05
			continue
		empty_checks = 0
		var target: Node3D = enemies[0] as Node3D
		game.player.global_position = target.global_position + Vector3(1.4, 0.0, 0.0)
		var dir: Vector3 = target.global_position - game.player.global_position
		game.player.get_node("Model").rotation.y = atan2(dir.x, dir.z)
		CombatSystem.heal_player(999.0)
		game.player.attack()
		await _frames(4)
		waited += 0.07
	_check(_alive_enemies().is_empty(), "every enemy of the encounter is down")


## Phase 7: stand still and survive the wave until the timer ends.
func _hold_out(duration: float) -> void:
	var waited := 0.0
	while waited < duration + 6.0:
		var stage := MissionSystem.get_active_stage()
		if stage.is_empty() or str(stage.get("type", "")) != "survive":
			return
		CombatSystem.heal_player(999.0)
		await get_tree().create_timer(0.5).timeout
		waited += 0.5
	_check(waited < duration + 6.0, "the survive stage finished in time")


func _alive_enemies() -> Array:
	var list: Array = []
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as EnemyFighter
		if enemy != null and not enemy.is_dead:
			list.append(enemy)
	return list


func _npc_for_effect(effect: String) -> NPC:
	for node in get_tree().get_nodes_in_group("interactable"):
		if node is NPC and node.dialogue_id != "":
			var path := "res://data/dialogues/%s.json" % node.dialogue_id
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if typeof(data) == TYPE_DICTIONARY and str(data.get("effect", "")) == effect:
				return node
	return null


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
		await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: " + label)
